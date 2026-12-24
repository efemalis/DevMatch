using System.Net;
using System.Net.Http.Headers;
using System.Text.Json;
using System.Text.Json.Serialization;
using System.Text.RegularExpressions;
using Microsoft.Extensions.Caching.Memory;

namespace DevMatch.Api.Services.Evidence;

/// <summary>Kod, web'deki ScanErrorCode ile aynıdır: user, empty, limit, network.</summary>
public class ScanException(string code, long? resetAt = null) : Exception(code)
{
    public string Code { get; } = code;
    public long? ResetAt { get; } = resetAt;
}

/// <summary>
/// GitHub'ın herkese açık adreslerinden proje dosyalarını okur; web'deki
/// src/lib/github.ts ile aynı adımları izler. GitHub:Token tanımlıysa saatte
/// 60 yerine 5000 istek hakkı olur.
/// </summary>
public partial class GitHubScanner(IHttpClientFactory http, IMemoryCache cache, IConfiguration config)
{
    public delegate Task OnStep(string stage, int percent, params string[] lines);

    private readonly string _api = config["GitHub:ApiUrl"] ?? "https://api.github.com";
    private readonly string _raw = config["GitHub:RawUrl"] ?? "https://raw.githubusercontent.com";

    private const int MaxRepos = 8;
    private const int MaxFile = 60_000;
    private static readonly TimeSpan CacheFor = TimeSpan.FromMinutes(30);

    private record ApiUser(string Login, string? Name, string? Bio, string? Location);
    private record ApiRepo(
        string Name, bool Fork, bool Archived, int Size, string? Language, string? Description,
        [property: JsonPropertyName("default_branch")] string DefaultBranch,
        [property: JsonPropertyName("created_at")] DateTimeOffset CreatedAt,
        [property: JsonPropertyName("pushed_at")] DateTimeOffset? PushedAt);
    private record ApiNode(string Path, string Type, long? Size);
    private record ApiTree(List<ApiNode> Tree);

    [GeneratedRegex(@"[?&]page=([0-9]+)[^>]*>;\s*rel=""last""", RegexOptions.CultureInvariant)]
    private static partial Regex LastPage();
    [GeneratedRegex(@"\.(min|config|d)\.[a-zA-Z0-9_]+\z", RegexOptions.CultureInvariant)]
    private static partial Regex Generated();

    private static string? Header(HttpResponseMessage res, string name) => res.Headers.TryGetValues(name, out var v) ? v.FirstOrDefault() : null;
    private static long? HeaderNumber(HttpResponseMessage res, string name) => long.TryParse(Header(res, name), out var n) ? n : null;

    private async Task<HttpResponseMessage> Get(string url, bool api, CancellationToken ct)
    {
        using var req = new HttpRequestMessage(HttpMethod.Get, url);
        req.Headers.UserAgent.ParseAdd("DevMatch/2.0");
        var token = config["GitHub:Token"];
        // Anahtar yalnızca API adresine gönderilir.
        if (api && !string.IsNullOrWhiteSpace(token)) req.Headers.Authorization = new AuthenticationHeaderValue("Bearer", token.Trim());

        HttpResponseMessage res;
        using var timeout = CancellationTokenSource.CreateLinkedTokenSource(ct);
        timeout.CancelAfter(TimeSpan.FromSeconds(20));
        try
        {
            res = await http.CreateClient().SendAsync(req, timeout.Token);
        }
        catch (Exception e) when (e is HttpRequestException or OperationCanceledException && !ct.IsCancellationRequested)
        {
            throw new ScanException("network");
        }

        if (res.StatusCode == HttpStatusCode.TooManyRequests ||
            (res.StatusCode == HttpStatusCode.Forbidden && (Header(res, "x-ratelimit-remaining") == "0" || Header(res, "retry-after") != null)))
        {
            var wait = HeaderNumber(res, "retry-after") * 1000;
            throw new ScanException("limit", wait != null ? DateTimeOffset.UtcNow.ToUnixTimeMilliseconds() + wait : HeaderNumber(res, "x-ratelimit-reset") * 1000);
        }
        // 401, tanımlı anahtarın geçersiz olduğunu gösterir.
        if ((int)res.StatusCode >= 500 || res.StatusCode == HttpStatusCode.Unauthorized) throw new ScanException("network");
        return res;
    }

    private Task<HttpResponseMessage> Api(string path, CancellationToken ct) => Get($"{_api}{path}", true, ct);

    private static async Task<T> Read<T>(HttpResponseMessage res, CancellationToken ct)
    {
        try
        {
            return (await res.Content.ReadFromJsonAsync<T>(WebJson.Options, ct))!;
        }
        catch (JsonException)
        {
            throw new ScanException("network");
        }
    }

    /// <summary>Önce her dilin en güncel reposu, sonra kalan en güncel repolar.</summary>
    private static List<ApiRepo> ChooseRepos(List<ApiRepo> repos, int max)
    {
        var recent = repos.OrderByDescending(r => r.PushedAt).ToList();
        return recent.Where(r => !string.IsNullOrEmpty(r.Language)).DistinctBy(r => r.Language)
            .Concat(recent).Distinct().Take(max).OrderByDescending(r => r.PushedAt).ToList();
    }

    /// <summary>Her dil için, dosyayı en çok içeren repodan tek bir kaynak dosya okunur.</summary>
    private static IEnumerable<(RepoFacts Repo, string Path)> PickSources(List<RepoFacts> repos)
    {
        foreach (var skill in SkillCatalogue.Skills.Where(s => s.Ext.Length > 0))
        {
            var best = repos
                .Select(repo => (Repo: repo, Own: repo.Paths.Where(p => SkillCatalogue.HasExt(p, skill.Ext) && !Generated().IsMatch(p)).ToList()))
                .MaxBy(x => x.Own.Count);
            if (best.Own.Count > 0)
                yield return (best.Repo, best.Own.OrderBy(SkillCatalogue.Depth).ThenBy(p => p.Length).First());
        }
    }

    public async Task<Snapshot> Fetch(string user, OnStep onStep, CancellationToken ct)
    {
        var cacheKey = $"github:{user.ToLowerInvariant()}";
        if (cache.TryGetValue(cacheKey, out Snapshot? hit) && hit != null)
        {
            await onStep("extracting", 85, hit.Repos.SelectMany(r => r.Files.Select(f => $"{r.Name}/{f.Path}")).ToArray());
            return hit;
        }

        await onStep("fetching", 5, $"GET /users/{user}");
        using var profileRes = await Api($"/users/{Uri.EscapeDataString(user)}", ct);
        if (profileRes.StatusCode == HttpStatusCode.NotFound) throw new ScanException("user");
        if (!profileRes.IsSuccessStatusCode) throw new ScanException("network");
        var profile = await Read<ApiUser>(profileRes, ct);
        var login = Uri.EscapeDataString(profile.Login);

        await onStep("fetching", 10, $"GET /users/{profile.Login}/repos");
        using var listRes = await Api($"/users/{login}/repos?per_page=100&sort=pushed&type=owner", ct);
        if (!listRes.IsSuccessStatusCode) throw new ScanException("network");
        var eligible = (await Read<List<ApiRepo>>(listRes, ct)).Where(r => !r.Fork && !r.Archived && r.Size > 0 && r.PushedAt != null).ToList();
        if (eligible.Count == 0) throw new ScanException("empty");

        var left = HeaderNumber(listRes, "x-ratelimit-remaining") ?? 60;
        var chosen = ChooseRepos(eligible, (int)Math.Min(MaxRepos, left / 2));
        if (chosen.Count == 0) throw new ScanException("limit", HeaderNumber(listRes, "x-ratelimit-reset") * 1000);

        var since = DateTime.UtcNow.AddDays(-365).ToString("yyyy-MM-dd'T'HH:mm:ss'Z'", System.Globalization.CultureInfo.InvariantCulture);
        List<RepoFacts> repos = [];
        foreach (var (i, r) in chosen.Index())
        {
            await onStep("fetching", 12 + (int)Math.Round(i / (double)chosen.Count * 40), $"{profile.Login}/{r.Name}");
            var root = $"/repos/{login}/{Uri.EscapeDataString(r.Name)}";
            var treeTask = Api($"{root}/git/trees/{Uri.EscapeDataString(r.DefaultBranch)}?recursive=1", ct);
            var commitsTask = Api($"{root}/commits?per_page=1&since={since}&author={login}", ct);
            await Task.WhenAll(treeTask, commitsTask);
            using var tree = await treeTask;
            using var commits = await commitsTask;
            if (!tree.IsSuccessStatusCode) continue; // Boş veya erişime kapatılmış repo.
            repos.Add(new RepoFacts
            {
                Name = r.Name,
                Branch = r.DefaultBranch,
                Language = r.Language ?? "",
                Description = r.Description ?? "",
                CreatedAt = r.CreatedAt.ToUnixTimeMilliseconds(),
                PushedAt = r.PushedAt!.Value.ToUnixTimeMilliseconds(),
                Commits = commits.IsSuccessStatusCode ? await CountCommits(commits, ct) : 0,
                Paths = (await Read<ApiTree>(tree, ct)).Tree.Where(n => n.Type == "blob" && (n.Size ?? 0) <= MaxFile).Select(n => n.Path).ToList(),
            });
        }
        if (repos.Count == 0) throw new ScanException("empty");

        var wanted = repos
            .SelectMany(repo => SkillCatalogue.PickFiles(repo.Paths).Select(path => (Repo: repo, Path: path)))
            .Concat(PickSources(repos))
            .Distinct()
            .ToList();
        for (var i = 0; i < wanted.Count; i += 6)
        {
            var batch = wanted.Skip(i).Take(6).ToList();
            await onStep("extracting", 52 + (int)Math.Round(i / (double)wanted.Count * 38), batch.Select(w => $"{w.Repo.Name}/{w.Path}").ToArray());
            var texts = await Task.WhenAll(batch.Select(async w =>
            {
                using var res = await Get($"{_raw}/{ProfileBuilder.EncodePath(profile.Login, w.Repo.Name, w.Repo.Branch, w.Path)}", false, ct);
                return res.IsSuccessStatusCode ? await res.Content.ReadAsStringAsync(ct) : null;
            }));
            foreach (var (w, text) in batch.Zip(texts))
                if (text != null) w.Repo.Files.Add(new RepoFile(w.Path, text));
        }
        foreach (var repo in repos)
        {
            repo.Files = repo.Files.OrderBy(f => SkillCatalogue.Depth(f.Path)).ThenBy(f => f.Path, SkillCatalogue.PathOrder).ToList();
            repo.Paths = repo.Paths.Where(p => !SkillCatalogue.IsVendored(p)).Take(4000).ToList();
        }

        var name = string.IsNullOrWhiteSpace(profile.Name) ? profile.Login : profile.Name.Trim();
        var data = new Snapshot(profile.Login, name, profile.Bio?.Trim() ?? "", profile.Location?.Trim() ?? "", eligible.Count, repos);
        cache.Set(cacheKey, data, CacheFor);
        return data;
    }

    /// <summary>Tek kayıtlık sayfanın son sayfa numarası, toplam kayıt sayısıdır.</summary>
    private static async Task<int> CountCommits(HttpResponseMessage res, CancellationToken ct)
    {
        var last = LastPage().Match(Header(res, "link") ?? "");
        return last.Success ? int.Parse(last.Groups[1].Value) : (await Read<List<JsonElement>>(res, ct)).Count;
    }
}
