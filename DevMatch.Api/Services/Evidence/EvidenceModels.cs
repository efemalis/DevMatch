using System.Text.Encodings.Web;
using System.Text.Json;
using System.Text.Json.Serialization;

namespace DevMatch.Api.Services.Evidence;

// Bu türler web projesindeki src/types.ts ile aynı JSON'u üretir.

/// <summary>CV'den çıkarılan, henüz denetlenmemiş iddia.</summary>
public record CvClaim(string Text, List<string> Skills, bool? Closed = null);

public record CodeSnippet(string Repo, string Path, int Start, string Code, List<int> Hits, string? Url);

public record EvidenceClaim(string Id, string Text, string Status, List<string> Skills, Dictionary<string, string>? SkillStatus, List<CodeSnippet> Snippets);

public record TimelineRow(string Skill, long From, long To, List<string> Repos);

public record ProfileRepo(string Name, string Language, string Color, int Commits, string Description);

public record LiveInfo(long At, bool Cv, int Repos, int Eligible, int Files, List<string> Signals);

public record EvidenceReport
{
    public string Id { get; init; } = "me";
    public string Name { get; init; } = "";
    public string Title { get; init; } = "Developer";
    public string Location { get; init; } = "";
    public string Github { get; init; } = "";
    public string Email { get; init; } = "";
    public string Phone { get; init; } = "";
    public string Bio { get; init; } = "";
    public int LastCommitDays { get; init; }
    public int CommitsLastYear { get; init; }
    public int ArchScore { get; init; }
    public int ActScore { get; init; }
    public List<EvidenceClaim> Claims { get; init; } = [];
    public List<EvidenceClaim> Extra { get; init; } = [];
    public List<TimelineRow> Timeline { get; init; } = [];
    public List<ProfileRepo> Repos { get; init; } = [];
    public List<string> Experience { get; init; } = [];
    public List<string> Education { get; init; } = [];
    public List<string> Languages { get; init; } = [];
    public LiveInfo? Live { get; init; }
}

/// <summary>Taramanın GitHub'dan aldığı her şey. Puanlama yalnızca buna bakar.</summary>
public record Snapshot(string Login, string Name, string Bio, string Location, int Eligible, List<RepoFacts> Repos);

public record RepoFile(string Path, string Text);

public class RepoFacts
{
    public string Name { get; set; } = "";
    public string Branch { get; set; } = "";
    public string Language { get; set; } = "";
    public string Description { get; set; } = "";
    public long CreatedAt { get; set; }
    public long PushedAt { get; set; }
    public int Commits { get; set; }
    public List<string> Paths { get; set; } = [];
    public List<RepoFile> Files { get; set; } = [];
}

public static class WebJson
{
    public static readonly JsonSerializerOptions Options = new(JsonSerializerDefaults.Web)
    {
        DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull,
        Encoder = JavaScriptEncoder.UnsafeRelaxedJsonEscaping,
    };

    public static string Write<T>(T value) => JsonSerializer.Serialize(value, Options);
    public static T Read<T>(string json) => JsonSerializer.Deserialize<T>(json, Options)!;
}
