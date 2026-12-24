using System.Net.Http.Headers;
using System.Text.Json;
using System.Text.Json.Serialization;
using DevMatch.Api.Data;
using DevMatch.Api.Entities;
using Microsoft.EntityFrameworkCore;

namespace DevMatch.Api.Services;

public class AnalysisBackgroundWorker : BackgroundService
{
    private readonly AnalysisQueue _queue;
    private readonly IServiceScopeFactory _scopeFactory;
    private readonly IHttpClientFactory _httpFactory;
    private readonly IConfiguration _config;
    private readonly ILogger<AnalysisBackgroundWorker> _logger;

    public AnalysisBackgroundWorker(
        AnalysisQueue queue,
        IServiceScopeFactory scopeFactory,
        IHttpClientFactory httpFactory,
        IConfiguration config,
        ILogger<AnalysisBackgroundWorker> logger)
    {
        _queue = queue;
        _scopeFactory = scopeFactory;
        _httpFactory = httpFactory;
        _config = config;
        _logger = logger;
    }

    private class GitHubRepoDto
    {
        [JsonPropertyName("name")] public string Name { get; set; } = string.Empty;
        [JsonPropertyName("html_url")] public string HtmlUrl { get; set; } = string.Empty;
        [JsonPropertyName("description")] public string? Description { get; set; }
        [JsonPropertyName("language")] public string? Language { get; set; }
        [JsonPropertyName("fork")] public bool Fork { get; set; }
        [JsonPropertyName("archived")] public bool Archived { get; set; }
        [JsonPropertyName("size")] public int Size { get; set; }
        [JsonPropertyName("pushed_at")] public DateTime? PushedAt { get; set; }
    }

    private class GitHubContentDto
    {
        [JsonPropertyName("name")] public string Name { get; set; } = string.Empty;
        [JsonPropertyName("path")] public string Path { get; set; } = string.Empty;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        // Uygulama yeniden başladığında yarım kalan işleri kuyruğa geri al
        using (var scope = _scopeFactory.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
            var pending = await db.AnalysisJobs
                .Where(j => j.Status != JobStatus.Done && j.Status != JobStatus.Failed)
                .ToListAsync(stoppingToken);

            foreach (var j in pending)
            {
                await _queue.EnqueueAsync(
                    new AnalysisWorkItem(j.Id, j.UserId, j.GitHubUsername, j.CvText),
                    stoppingToken);
            }
        }

        await foreach (var work in _queue.ReadAllAsync(stoppingToken))
        {
            await ProcessJobAsync(work, stoppingToken);
        }
    }

    private async Task ProcessJobAsync(AnalysisWorkItem work, CancellationToken ct)
    {
        using var scope = _scopeFactory.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();

        var job = await db.AnalysisJobs.FindAsync(new object[] { work.JobId }, ct);
        if (job == null) return;

        try
        {
            job.Status = JobStatus.Fetching;
            await db.SaveChangesAsync(ct);

            var client = _httpFactory.CreateClient();
            client.DefaultRequestHeaders.UserAgent.Add(new ProductInfoHeaderValue("DevMatch", "2.0"));
            var token = _config["GitHub:Token"];
            if (!string.IsNullOrWhiteSpace(token))
                client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", token.Trim());
            var api = _config["GitHub:ApiUrl"]?.TrimEnd('/') ?? "https://api.github.com";

            var response = await client.GetAsync(
                $"{api}/users/{Uri.EscapeDataString(work.GitHubUsername)}/repos?sort=updated&per_page=30",
                ct);

            if (!response.IsSuccessStatusCode)
            {
                job.Status = JobStatus.Failed;
                job.ErrorMessage = $"GitHub API hatası: {(int)response.StatusCode}";
                job.CompletedAt = DateTime.UtcNow;
                await db.SaveChangesAsync(ct);
                return;
            }

            var json = await response.Content.ReadAsStringAsync(ct);
            var allRepos = JsonSerializer.Deserialize<List<GitHubRepoDto>>(json) ?? new();
            var repos = allRepos.Where(r => !r.Fork && !r.Archived && r.Size > 0).ToList();

            job.Status = JobStatus.Extracting;
            await db.SaveChangesAsync(ct);

            // En güncel 5 reponun kök dosyalarını tara (Truth Matrix 2.0 - Dosya Bazlı Kanıt)
            var repoFiles = new Dictionary<string, List<string>>(StringComparer.OrdinalIgnoreCase);
            foreach (var repo in repos.Take(5))
            {
                try
                {
                    var contentRes = await client.GetAsync(
                        $"{api}/repos/{Uri.EscapeDataString(work.GitHubUsername)}/{Uri.EscapeDataString(repo.Name)}/contents",
                        ct);

                    if (contentRes.IsSuccessStatusCode)
                    {
                        var contentJson = await contentRes.Content.ReadAsStringAsync(ct);
                        var files = JsonSerializer.Deserialize<List<GitHubContentDto>>(contentJson) ?? new();
                        repoFiles[repo.Name] = files.Select(f => f.Name).ToList();
                    }
                }
                catch
                {
                    // Tekil repo erişim hatası tüm analizi durdurmasın
                }
            }

            job.Status = JobStatus.Scoring;
            await db.SaveChangesAsync(ct);

            var languages = repos
                .Where(r => !string.IsNullOrWhiteSpace(r.Language))
                .GroupBy(r => r.Language!, StringComparer.OrdinalIgnoreCase)
                .OrderByDescending(g => g.Count())
                .Select(g => g.Key)
                .ToList();

            var describedCount = repos.Count(r => !string.IsNullOrWhiteSpace(r.Description));
            var recentCount = repos.Count(r => r.PushedAt.HasValue && r.PushedAt.Value >= DateTime.UtcNow.AddMonths(-6));
            var hasReadmeOrManifestCount = repoFiles.Values.Count(files =>
                files.Any(f => f.Equals("README.md", StringComparison.OrdinalIgnoreCase) ||
                               f.EndsWith(".csproj", StringComparison.OrdinalIgnoreCase) ||
                               f.Equals("pubspec.yaml", StringComparison.OrdinalIgnoreCase) ||
                               f.Equals("package.json", StringComparison.OrdinalIgnoreCase) ||
                               f.Equals("Dockerfile", StringComparison.OrdinalIgnoreCase)));

            // Developer Score 2.0 alt metrikleri
            int langScore = Math.Clamp(45 + languages.Count * 10 + hasReadmeOrManifestCount * 5, 40, 98);
            int archScore = Math.Clamp(40 + repos.Count * 4 + describedCount * 4 + hasReadmeOrManifestCount * 6, 40, 96);
            int actScore = Math.Clamp(38 + recentCount * 12, 35, 98);
            int totalScore = (int)Math.Round(langScore * 0.45 + archScore * 0.30 + actScore * 0.25);

            var claims = BuildFileAwareClaims(work.CvText, repos, repoFiles, work.GitHubUsername);

            var user = await db.Users.FirstOrDefaultAsync(u => u.Id == work.UserId, ct);
            if (user != null && user.Role == UserRole.Developer &&
                string.Equals(user.GitHubUsername, work.GitHubUsername, StringComparison.OrdinalIgnoreCase))
            {
                user.LangScore = langScore;
                user.ArchScore = archScore;
                user.ActScore = actScore;
                if (languages.Count > 0) user.TopStack = languages.Take(6).ToList();
            }

            var payload = new
            {
                jobId = job.Id,
                gitHubUsername = work.GitHubUsername,
                reposScanned = repos.Count,
                filesInspectedRepos = repoFiles.Count,
                scores = new { langScore, archScore, actScore, totalScore },
                topStack = languages.Take(6).ToList(),
                summary = $"{repos.Count} özgün repo ve {repoFiles.Count} reponun dosya yapısı tarandı. {languages.Count} dil, son 6 ayda {recentCount} aktif proje tespit edildi.",
                claims
            };

            job.ResultJson = JsonSerializer.Serialize(payload);
            job.Status = JobStatus.Done;
            job.CompletedAt = DateTime.UtcNow;
            await db.SaveChangesAsync(ct);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Analysis job {JobId} failed.", work.JobId);
            job.Status = JobStatus.Failed;
            job.ErrorMessage = ex.Message;
            job.CompletedAt = DateTime.UtcNow;
            await db.SaveChangesAsync(ct);
        }
    }

    private static List<object> BuildFileAwareClaims(
        string cvText,
        List<GitHubRepoDto> repos,
        Dictionary<string, List<string>> repoFiles,
        string username)
    {
        var rules = new (string Tech, string[] CvKeys, string[] FileMarkers)[]
        {
            ("C# / .NET", new[] { "c#", ".net", "aspnet", "asp.net" }, new[] { ".csproj", ".sln", "Program.cs" }),
            ("Flutter / Dart", new[] { "flutter", "dart" }, new[] { "pubspec.yaml" }),
            ("TypeScript / JS", new[] { "typescript", "nextjs", "next.js", "react", "javascript", "node" }, new[] { "package.json", "tsconfig.json" }),
            ("Python", new[] { "python", "fastapi", "django" }, new[] { "requirements.txt", "pyproject.toml" }),
            ("Go", new[] { "golang", " go " }, new[] { "go.mod" }),
            ("Docker", new[] { "docker", "container", "kubernetes" }, new[] { "Dockerfile", "docker-compose.yml" }),
            ("SQL / Veritabanı", new[] { "sql", "mssql", "postgres", "postgresql", "supabase" }, new[] { ".sql" })
        };

        var lowerCv = $" {cvText.ToLowerInvariant()} ";
        var results = new List<object>();

        foreach (var (tech, cvKeys, fileMarkers) in rules)
        {
            if (!cvKeys.Any(k => lowerCv.Contains(k))) continue;

            // 1) Dosya seviyesinde kanıt ara
            string? fileMatchRepo = null;
            string? matchedFile = null;
            foreach (var (repoName, files) in repoFiles)
            {
                var found = files.FirstOrDefault(f =>
                    fileMarkers.Any(m => f.EndsWith(m, StringComparison.OrdinalIgnoreCase)));
                if (found != null)
                {
                    fileMatchRepo = repoName;
                    matchedFile = found;
                    break;
                }
            }

            // 2) Repo seviyesinde kanıt ara
            var matchedRepos = repos.Where(r =>
            {
                var blob = $"{r.Name} {r.Description} {r.Language}".ToLowerInvariant();
                return cvKeys.Any(k => blob.Contains(k.Trim()));
            }).ToList();

            if (fileMatchRepo != null && matchedFile != null)
            {
                results.Add(new
                {
                    claim = $"{tech} deneyimi",
                    cvQuote = $"CV metninde {tech} yetkinliği belirtildi.",
                    state = "Verified",
                    filePath = $"github.com/{username}/{fileMatchRepo}/{matchedFile}",
                    explanation = $"Güçlü dosya kanıtı: '{matchedFile}' dosyası ve {Math.Max(1, matchedRepos.Count)} repo ile doğrulandı."
                });
            }
            else if (matchedRepos.Count >= 2)
            {
                results.Add(new
                {
                    claim = $"{tech} deneyimi",
                    cvQuote = $"CV metninde {tech} yetkinliği belirtildi.",
                    state = "Verified",
                    filePath = $"github.com/{username}/{matchedRepos[0].Name}",
                    explanation = $"Güçlü repo kanıtı: {matchedRepos.Count} bağımsız public repoda doğrulandı."
                });
            }
            else if (matchedRepos.Count == 1)
            {
                results.Add(new
                {
                    claim = $"{tech} deneyimi",
                    cvQuote = $"CV metninde {tech} yetkinliği belirtildi.",
                    state = "Partial",
                    filePath = $"github.com/{username}/{matchedRepos[0].Name}",
                    explanation = $"Kısmi kanıt: Yalnızca 1 repoda ({matchedRepos[0].Name}) tespit edildi."
                });
            }
            else
            {
                results.Add(new
                {
                    claim = $"{tech} deneyimi",
                    cvQuote = $"CV metninde {tech} yetkinliği belirtildi.",
                    state = "NoEvidence",
                    filePath = (string?)null,
                    explanation = "Taranan public repolarda ve proje dosyalarında doğrudan kanıt bulunamadı."
                });
            }
        }

        if (results.Count == 0)
        {
            results.Add(new
            {
                claim = "Genel GitHub aktivitesi",
                cvQuote = "CV metninde belirgin teknik anahtar kelime bulunamadı.",
                state = repos.Count > 0 ? "Partial" : "NoEvidence",
                filePath = repos.FirstOrDefault()?.HtmlUrl,
                explanation = $"{repos.Count} özgün public repo incelendi."
            });
        }

        return results;
    }
}