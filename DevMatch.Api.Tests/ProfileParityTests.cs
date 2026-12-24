using System.Text.Json.Nodes;
using DevMatch.Api.Services.Evidence;
using Xunit;

namespace DevMatch.Api.Tests;

/// <summary>
/// Web projesi (src/lib/profile.ts) ile API'nin aynı dosyalardan birebir aynı
/// raporu ürettiğini denetler. Örnekler web'deki "npm run export-parity" ile
/// yazılır; DEVMATCH_PARITY_DIR başka bir örnek klasörü gösterebilir.
/// </summary>
public class ProfileParityTests
{
    private record JobCase(List<string> Stack, Weights Weights, int Score);
    private record Weights(int Lang, int Arch, int Act);
    private record ParityCase(long Now, Snapshot Snapshot, List<CvClaim> Claims, List<List<string>> Picks, JsonNode Report, List<JobCase> Jobs);

    public static TheoryData<string> Files()
    {
        var dir = Environment.GetEnvironmentVariable("DEVMATCH_PARITY_DIR") ?? Path.Combine(AppContext.BaseDirectory, "Fixtures");
        return new TheoryData<string>(Directory.GetFiles(dir, "*.json"));
    }

    [Theory]
    [MemberData(nameof(Files))]
    public void Ayni_dosyalara_ayni_rapor(string file)
    {
        var c = WebJson.Read<ParityCase>(File.ReadAllText(file));
        var report = ProfileBuilder.Build(c.Snapshot, c.Claims, c.Now);

        var differences = new List<string>();
        Compare("rapor", c.Report, JsonNode.Parse(WebJson.Write(report)), differences);
        Assert.True(differences.Count == 0, string.Join('\n', differences.Take(20)));
        Assert.Equal(c.Picks, c.Snapshot.Repos.Select(r => SkillCatalogue.PickFiles(r.Paths)));
        Assert.Equal(c.Jobs.Select(j => j.Score), c.Jobs.Select(j => ProfileBuilder.MatchScore(report, j.Stack, j.Weights.Lang, j.Weights.Arch, j.Weights.Act)));
    }

    private static void Compare(string at, JsonNode? expected, JsonNode? actual, List<string> differences)
    {
        if (expected is JsonObject e && actual is JsonObject a)
        {
            foreach (var key in e.Select(p => p.Key).Union(a.Select(p => p.Key))) Compare($"{at}.{key}", e[key], a[key], differences);
        }
        else if (expected is JsonArray x && actual is JsonArray y)
        {
            if (x.Count != y.Count) differences.Add($"{at}: {x.Count} yerine {y.Count} öğe");
            for (var i = 0; i < Math.Min(x.Count, y.Count); i++) Compare($"{at}[{i}]", x[i], y[i], differences);
        }
        else if (!JsonNode.DeepEquals(expected, actual))
        {
            differences.Add($"{at}: {expected?.ToJsonString()} yerine {actual?.ToJsonString()}");
        }
    }
}
