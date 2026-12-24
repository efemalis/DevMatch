using System.Globalization;
using System.Reflection;
using System.Text.Json;
using System.Text.RegularExpressions;

namespace DevMatch.Api.Services.Evidence;

/// <summary>
/// Hangi proje dosyasının hangi teknolojiyi kanıtladığını söyleyen sözlük.
/// Kaynağı web projesindeki src/lib/skills.ts dosyasıdır; skills.json oradan
/// "npm run export-skills" ile üretilir, elle değiştirilmez.
/// </summary>
public static class SkillCatalogue
{
    public record Rule(Regex File, Regex? Line, bool Weak);
    public record Skill(string Name, int Order, string[] Aliases, string[] Ext, Rule[] Rules);

    private record PatternJson(string Re, bool I);
    private record RuleJson(PatternJson File, PatternJson? Line, bool Weak);
    private record SkillJson(string Name, int Order, string[]? Aliases, string[]? Ext, RuleJson[] Rules);
    private record PickJson(PatternJson File, int Max);
    private record CatalogueJson(SkillJson[] Skills, PickJson[] Picks, PatternJson Vendored, PatternJson Ci, PatternJson Dockerfile, PatternJson Compose);

    public static readonly IReadOnlyList<Skill> Skills;
    public static readonly Regex Ci;
    public static readonly Regex Dockerfile;
    public static readonly Regex Compose;

    /// <summary>Sunucunun dil ayarından etkilenmeyen sıralama.</summary>
    public static readonly StringComparer PathOrder = StringComparer.Create(CultureInfo.GetCultureInfo("en-US"), ignoreCase: false);

    private static readonly (Regex File, int Max)[] Picks;
    private static readonly Regex Vendored;
    private static readonly Dictionary<string, Skill> ByName;

    static SkillCatalogue()
    {
        using var stream = Assembly.GetExecutingAssembly().GetManifestResourceStream("skills.json")!;
        var data = JsonSerializer.Deserialize<CatalogueJson>(stream, new JsonSerializerOptions(JsonSerializerDefaults.Web))!;

        Skills = data.Skills
            .Select(s => new Skill(s.Name, s.Order, s.Aliases ?? [], s.Ext ?? [],
                s.Rules.Select(r => new Rule(Compile(r.File), r.Line == null ? null : Compile(r.Line), r.Weak)).ToArray()))
            .ToList();
        Picks = data.Picks.Select(p => (Compile(p.File), p.Max)).ToArray();
        Vendored = Compile(data.Vendored);
        Ci = Compile(data.Ci);
        Dockerfile = Compile(data.Dockerfile);
        Compose = Compile(data.Compose);
        ByName = Skills
            .SelectMany(s => s.Aliases.Prepend(s.Name).Select(n => (Key: n.ToLowerInvariant(), Skill: s)))
            .GroupBy(x => x.Key)
            .ToDictionary(g => g.Key, g => g.Last().Skill);
    }

    // Türkçe Windows'ta "i" ile "I" eşleşsin diye kültürden bağımsız çalışır.
    private static Regex Compile(PatternJson p) =>
        new(p.Re, RegexOptions.CultureInvariant | (p.I ? RegexOptions.IgnoreCase : RegexOptions.None), TimeSpan.FromSeconds(2));

    public static Skill? Find(string name) => ByName.GetValueOrDefault(name.Trim().ToLowerInvariant());

    /// <summary>İlanda serbest yazılan adı sözlükteki adla eşler.</summary>
    public static string Canonical(string name) => Find(name)?.Name ?? name.Trim();

    public static bool IsVendored(string path) => Vendored.IsMatch(path);

    public static bool HasExt(string path, string[] ext) =>
        ext.Contains(path[(path.LastIndexOf('.') + 1)..].ToLowerInvariant()) && !IsVendored(path);

    public static int Depth(string path) => path.Count(c => c == '/') + 1;

    /// <summary>Okunacak dosyalar. Kök dizine yakın olan önce gelir.</summary>
    public static List<string> PickFiles(IEnumerable<string> paths, int max = 14)
    {
        var own = paths.Where(p => !IsVendored(p)).OrderBy(Depth).ThenBy(p => p, PathOrder).ToList();
        return Picks.SelectMany(pick => own.Where(p => pick.File.IsMatch(p)).Take(pick.Max)).Distinct().Take(max).ToList();
    }
}
