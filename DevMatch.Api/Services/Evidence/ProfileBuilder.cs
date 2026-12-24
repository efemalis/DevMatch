using System.Text.RegularExpressions;

namespace DevMatch.Api.Services.Evidence;

/// <summary>
/// Tarama sonucunu profile çevirir. Web projesindeki src/lib/profile.ts ile
/// aynı girdiye aynı sonucu verir (bkz. DevMatch.Api.Tests).
/// </summary>
public static partial class ProfileBuilder
{
    private const double Day = 86_400_000;
    private const int Context = 3;
    private const int Window = 14;
    private const string Verified = "verified", Partial = "partial", Missing = "missing", Unverifiable = "unverifiable";

    private static readonly Dictionary<string, string> Colors = new()
    {
        ["C#"] = "#4f9d4a", ["TypeScript"] = "#4b8bd4", ["JavaScript"] = "#cdb94a", ["Dart"] = "#29a9a1", ["Go"] = "#45b4d6",
        ["Python"] = "#5b8fc7", ["Java"] = "#b8762f", ["Kotlin"] = "#a37bf0", ["Swift"] = "#e0694b", ["Rust"] = "#c98a6b",
        ["PHP"] = "#7a80b8", ["Ruby"] = "#b5443f", ["C++"] = "#e0608a", ["HTML"] = "#d0714e", ["CSS"] = "#8a6cc4",
    };

    private static readonly (string Name, int Points)[] ArchPoints =
        [("manifest", 15), ("layers", 25), ("tests", 25), ("ci", 15), ("container", 10), ("schema", 10)];

    private const RegexOptions Plain = RegexOptions.CultureInvariant;

    [GeneratedRegex(@"^\s*(?:#(?![a-zA-Z0-9_]*include)|//|--|<!--)", Plain)]
    private static partial Regex Comment();
    [GeneratedRegex(@"((?:password|passwd|pwd|secret|token|api[_-]?key|connection_?string)[a-zA-Z0-9_-]*[""']?\s*[:=]\s*).+", Plain | RegexOptions.IgnoreCase)]
    private static partial Regex Secret();
    [GeneratedRegex(@"\.(json|[a-zA-Z0-9_]+proj|toml|mod|txt|props|xml)\z", Plain)]
    private static partial Regex ManifestFile();
    [GeneratedRegex(@"\r?\n", Plain)]
    private static partial Regex LineBreak();
    [GeneratedRegex(@"(^|/)(tests?|__tests__|spec)/|\.(test|spec)\.[jt]sx?\z|Tests?\.cs\z|_test\.(go|dart|py)\z|(^|/)test_[^/]+\.py\z", Plain)]
    private static partial Regex Tests();
    [GeneratedRegex(@"\.csproj\z|(^|/)(package\.json|go\.mod|pubspec\.yaml|pom\.xml)\z", Plain)]
    private static partial Regex Project();
    [GeneratedRegex(@"(?:^|/)(?:src|lib|app|internal)/([^/]+)/", Plain)]
    private static partial Regex Layer();
    [GeneratedRegex(@"\.[a-zA-Z0-9_]+proj\z|(^|/)(package\.json|pubspec\.yaml|go\.mod|Cargo\.toml|requirements\.txt|pyproject\.toml|pom\.xml|build\.gradle(\.kts)?|Gemfile|composer\.json)\z", Plain)]
    private static partial Regex Manifest();
    [GeneratedRegex(@"(^|/)migrations?/", Plain | RegexOptions.IgnoreCase)]
    private static partial Regex Migration();
    [GeneratedRegex(@"\.(sql|prisma)\z", Plain)]
    private static partial Regex Schema();

    /// <summary>JavaScript'in encodeURIComponent'i ile aynı kaçışları yapar.</summary>
    private static string Encode(string part) =>
        Uri.EscapeDataString(part).Replace("%21", "!").Replace("%27", "'").Replace("%28", "(").Replace("%29", ")").Replace("%2A", "*");

    public static string EncodePath(params string[] parts) =>
        string.Join('/', parts.SelectMany(p => p.Split('/')).Select(Encode));

    private static double Round(double n) => Math.Floor(n + 0.5);

    /// <summary>Kanıt satırlarını çevresiyle keser, gizli olabilecek değerleri kapatır.</summary>
    private static CodeSnippet Cut(string login, ReadFile read, List<int> hits)
    {
        var (repo, file, lines) = read;
        var start = Math.Max(1, (hits.Count > 0 ? hits[0] : 1) - Context);
        var manifest = ManifestFile().IsMatch(file.Path);
        var code = string.Join('\n', lines.Skip(start - 1).Take(Window).Select(l =>
        {
            var shown = manifest ? l : Secret().Replace(l, "${1}•••", 1);
            return shown.Length > 200 ? shown[..200] : shown;
        })).TrimEnd();
        var end = start + code.Count(c => c == '\n');
        var url = $"https://github.com/{EncodePath(login, repo.Name, "blob", repo.Branch, file.Path)}";
        return new CodeSnippet(repo.Name, file.Path, start, code, hits.Where(h => h <= end).ToList(), hits.Count > 0 ? $"{url}#L{hits[0]}" : url);
    }

    private record Finding(string Status, List<CodeSnippet> Snippets, List<string> Repos);
    private record ReadFile(RepoFacts Repo, RepoFile File, string[] Lines);

    /// <summary>Bir teknolojinin repolardaki karşılığı. Doğrudan kanıt varsa dolaylı izler gösterilmez.</summary>
    private static Finding FindEvidence(SkillCatalogue.Skill skill, string login, List<RepoFacts> repos, List<ReadFile> files)
    {
        List<CodeSnippet> direct = [], indirect = [];
        List<string> inSource = [];
        foreach (var read in files)
        {
            foreach (var rule in skill.Rules)
            {
                if (!rule.File.IsMatch(read.File.Path)) continue;
                List<int> hits = rule.Line == null
                    ? [1]
                    : read.Lines.Index().Where(x => !Comment().IsMatch(x.Item) && rule.Line.IsMatch(x.Item)).Take(6).Select(x => x.Index + 1).ToList();
                if (hits.Count == 0) continue;
                (rule.Weak ? indirect : direct).Add(Cut(login, read, hits));
                break;
            }
        }
        if (skill.Ext.Length > 0)
        {
            var counts = repos.Select(r => (r.Name, N: r.Paths.Count(p => SkillCatalogue.HasExt(p, skill.Ext)))).ToList();
            var total = counts.Sum(c => c.N);
            inSource.AddRange(counts.Where(c => c.N > 0).Select(c => c.Name));
            var sample = files.FirstOrDefault(f => SkillCatalogue.HasExt(f.File.Path, skill.Ext));
            // Bir iki dosya kopyalanmış olabilir; dil için en az üç kaynak dosya aranır.
            if (total > 0 && sample != null) (total >= 3 ? direct : indirect).Add(Cut(login, sample, []));
        }
        List<string> ReposOf(List<CodeSnippet> list) => list.Select(s => s.Repo).Concat(inSource).Distinct().ToList();
        if (direct.Count > 0) return new Finding(Verified, direct.Take(3).ToList(), ReposOf(direct));
        if (indirect.Count > 0) return new Finding(Partial, indirect.Take(3).ToList(), ReposOf(indirect));
        return new Finding(Missing, [], []);
    }

    private static List<string> ArchSignals(List<RepoFacts> repos)
    {
        bool Any(Func<string, bool> test) => repos.Any(r => r.Paths.Any(test));
        bool Found(string signal) => signal switch
        {
            "manifest" => Any(p => Manifest().IsMatch(p)),
            "layers" => repos.Any(r =>
                r.Paths.Count(p => Project().IsMatch(p)) >= 2 ||
                r.Paths.Select(p => Layer().Match(p)).Where(m => m.Success).Select(m => m.Groups[1].Value).Distinct().Count() >= 4),
            // Flutter şablonunun hazır testi sayılmaz.
            "tests" => Any(p => Tests().IsMatch(p) && !p.EndsWith("test/widget_test.dart", StringComparison.Ordinal)),
            "ci" => Any(p => SkillCatalogue.Ci.IsMatch(p)),
            "container" => Any(p => SkillCatalogue.Dockerfile.IsMatch(p) || SkillCatalogue.Compose.IsMatch(p)),
            _ => Any(p => Migration().IsMatch(p) || Schema().IsMatch(p)),
        };
        return ArchPoints.Select(a => a.Name).Where(Found).ToList();
    }

    /// <summary>Yarısı son commit'in tazeliği, yarısı son bir yıldaki commit sayısı (200 commit tam puan).</summary>
    private static int ActivityScore(int lastCommitDays, int commits)
    {
        var fresh = lastCommitDays <= 7 ? 50 : lastCommitDays <= 30 ? 40 : lastCommitDays <= 90 ? 25 : lastCommitDays <= 180 ? 12 : 0;
        return fresh + (int)Math.Min(50, Round(commits / 4.0));
    }

    private static EvidenceClaim Judge(string id, CvClaim claim, Dictionary<string, Finding> findings)
    {
        if (claim.Skills.Count == 0) return new EvidenceClaim(id, claim.Text, Unverifiable, claim.Skills, null, []);
        var each = claim.Skills.Select(s => findings[s]).ToList();
        var status = each.All(f => f.Status == Verified) ? Verified : each.All(f => f.Status == Missing) ? Missing : Partial;
        // Kapalı kaynak olduğu söylenen iş public repoda aranmaz; aday ceza almaz.
        if (status == Missing && claim.Closed == true) status = Unverifiable;
        return new EvidenceClaim(
            id, claim.Text, status, claim.Skills,
            claim.Skills.Zip(each).ToDictionary(x => x.First, x => status == Unverifiable ? Unverifiable : x.Second.Status),
            each.SelectMany(f => f.Snippets.Take(2)).DistinctBy(s => (s.Repo, s.Path)).Take(4).ToList());
    }

    public static EvidenceReport Build(Snapshot snapshot, List<CvClaim> cv, long now)
    {
        var repos = snapshot.Repos;
        var files = repos.SelectMany(r => r.Files.Select(f => new ReadFile(r, f, LineBreak().Split(f.Text)))).ToList();
        var findings = SkillCatalogue.Skills.ToDictionary(s => s.Name, s => FindEvidence(s, snapshot.Login, repos, files));

        List<EvidenceClaim> FromCode(IEnumerable<string> names) => names
            .Select(name => (Name: name, Found: findings[name]))
            .Where(x => x.Found.Status != Missing)
            .OrderBy(x => x.Found.Status == Partial)
            .Select((x, i) => new EvidenceClaim($"code-{i + 1}", x.Name, x.Found.Status, [x.Name], null, x.Found.Snippets))
            .ToList();

        var claimed = cv.SelectMany(c => c.Skills).ToHashSet();
        var rest = SkillCatalogue.Skills.Select(s => s.Name).Where(n => !claimed.Contains(n)).ToList();
        var commits = repos.Sum(r => r.Commits);
        var lastCommitDays = (int)Math.Max(0, Math.Floor((now - repos.Max(r => r.PushedAt)) / Day));
        var signals = ArchSignals(repos);

        // Unvanda yalnızca sözlükteki programlama dilleri geçer.
        var top = repos
            .Where(r => r.Language != "")
            .GroupBy(r => r.Language)
            .Where(g => g.Key is not ("HTML" or "CSS") && SkillCatalogue.Find(g.Key) != null)
            .OrderByDescending(g => g.Sum(r => 1 + r.Commits))
            .Take(2)
            .Select(g => g.Key)
            .ToList();

        var timeline = SkillCatalogue.Skills
            .Where(s => findings[s.Name].Status == Verified)
            .Select(s =>
            {
                var seen = repos.Where(r => findings[s.Name].Repos.Contains(r.Name)).ToList();
                return (s.Order, Row: new TimelineRow(s.Name, seen.Min(r => Math.Min(r.CreatedAt, r.PushedAt)), seen.Max(r => r.PushedAt), seen.Select(r => r.Name).ToList()));
            })
            .OrderBy(x => x.Row.From).ThenByDescending(x => x.Row.To).ThenBy(x => x.Order)
            .Select(x => x.Row)
            .ToList();

        return new EvidenceReport
        {
            Name = snapshot.Name,
            Title = top.Count > 0 ? $"{string.Join(" & ", top)} Developer" : "Developer",
            Location = snapshot.Location,
            Github = snapshot.Login,
            Bio = snapshot.Bio,
            LastCommitDays = lastCommitDays,
            CommitsLastYear = commits,
            ArchScore = ArchPoints.Where(a => signals.Contains(a.Name)).Sum(a => a.Points),
            ActScore = ActivityScore(lastCommitDays, commits),
            // CV verilmediyse listelenen her şey doğrudan koddan gelir.
            Claims = cv.Count > 0 ? cv.Select((c, i) => Judge($"cv-{i + 1}", c, findings)).ToList() : FromCode(rest),
            Extra = cv.Count > 0 ? FromCode(rest) : [],
            Timeline = timeline,
            Repos = repos
                .OrderByDescending(r => r.Commits).ThenByDescending(r => r.PushedAt)
                .Take(5)
                .Select(r => new ProfileRepo(r.Name, r.Language == "" ? "–" : r.Language, Colors.GetValueOrDefault(r.Language, "#8a92a3"), r.Commits, r.Description))
                .ToList(),
            Live = new LiveInfo(now, cv.Count > 0, repos.Count, snapshot.Eligible, repos.Sum(r => r.Files.Count), signals),
        };
    }

    /// <summary>İlan uyumu; src/lib/match.ts içindeki matchJob ile aynı hesap.</summary>
    public static int MatchScore(EvidenceReport profile, List<string> stack, int lang, int arch, int act)
    {
        double Best(string wanted) => profile.Claims.Concat(profile.Extra)
            .SelectMany(c => c.Skills
                .Where(s => string.Equals(SkillCatalogue.Canonical(s), SkillCatalogue.Canonical(wanted), StringComparison.OrdinalIgnoreCase))
                .Select(s => c.SkillStatus?.GetValueOrDefault(s) ?? c.Status))
            .Select(status => status == Verified ? 1 : status == Partial ? 0.5 : 0)
            .DefaultIfEmpty(0)
            .Max();
        var coverage = stack.Count > 0 ? Round(stack.Sum(Best) / stack.Count * 100) : 0;
        return (int)Round((coverage * lang + profile.ArchScore * arch + profile.ActScore * act) / Math.Max(1, lang + arch + act));
    }
}
