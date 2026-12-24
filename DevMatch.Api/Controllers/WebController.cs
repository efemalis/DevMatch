using System.Globalization;
using System.Security.Claims;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using DevMatch.Api.Data;
using DevMatch.Api.Entities;
using DevMatch.Api.Services;
using DevMatch.Api.Services.Evidence;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace DevMatch.Api.Controllers;

/// <summary>
/// Web sitesinin uçları. Mobil uygulamanın kullandığı uçlardan bağımsızdır,
/// ama ilan, başvuru, davet ve kısa liste kayıtları ortaktır.
/// </summary>
[ApiController]
[Route("api/web")]
[Authorize]
[RequestSizeLimit(200_000)]
public partial class WebController(AppDbContext db, WebStateBuilder states, EvidenceScanQueue scans) : ControllerBase
{
    private const string Company = nameof(UserRole.Company);
    private const string Developer = nameof(UserRole.Developer);
    private static readonly SemaphoreSlim SlotLock = new(1, 1);
    private static readonly TimeZoneInfo Istanbul = TimeZoneInfo.FindSystemTimeZoneById("Europe/Istanbul");
    private static readonly CultureInfo Turkish = CultureInfo.GetCultureInfo("tr-TR");

    public record JobRequest(string Title, string? Location, string? Summary, List<string>? Stack, WeightsRequest? Weights,
        string? Team, string? About, string? Seniority, string? WorkMode, string? Employment, string? Salary, string? Education,
        List<string>? Expectations, List<string>? Conditions, List<string>? Benefits);
    public record WeightsRequest(int Lang, int Arch, int Act);
    public record StageRequest(string Stage);
    public record InviteRequest(List<long> Slots, string? Note);
    public record SlotRequest(long Slot);
    public record TextRequest(string Text);
    public record NoteRequest(Guid CandidateId, string Text);
    public record SavedRequest(bool On);
    public record PublicRequest(bool On);
    public record NoticesRequest(Guid? Id);
    public record ScanRequest(string Github, string? CvName, List<CvClaim>? Claims, bool Consent);

    /// <summary>GitHub kuralı: harf, rakam ve tek tire; en çok 39 karakter.</summary>
    [GeneratedRegex(@"^[a-z0-9](?:[a-z0-9]|-(?=[a-z0-9])){0,38}\z", RegexOptions.IgnoreCase | RegexOptions.CultureInvariant)]
    private static partial Regex GitHubName();

    private Guid UserId => Guid.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out var id) ? id : Guid.Empty;
    private static string Clip(string? s, int max) => (s ?? "").Trim() is var t && t.Length > max ? t[..max] : (s ?? "").Trim();
    private static List<string> Clip(List<string>? list, int count, int max) =>
        (list ?? []).Select(s => Clip(s, max)).Where(s => s != "").Distinct().Take(count).ToList();
    private IActionResult Fail(int status, string message) => StatusCode(status, new { message });

    // ---------------------------------------------------------------- Okuma

    /// <summary>`rev` son alınan sürümdür; değişiklik yoksa gövdesiz 204 döner.</summary>
    [HttpGet("state")]
    public async Task<IActionResult> State([FromQuery] string? rev)
    {
        var user = await db.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == UserId);
        if (user == null) return Unauthorized();
        var json = WebJson.Write(await states.Build(user));
        var current = Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(json)))[..16];
        return rev == current ? NoContent() : Content($$"""{"rev":"{{current}}","db":{{json}}}""", "application/json", Encoding.UTF8);
    }

    /// <summary>Yalnızca geliştiricinin herkese açtığı rapor girişsiz görülür.</summary>
    [AllowAnonymous]
    [HttpGet("reports/{id:guid}")]
    public async Task<IActionResult> Report(Guid id)
    {
        var evidence = await db.WebEvidence.AsNoTracking().FirstOrDefaultAsync(e => e.UserId == id && e.IsPublic);
        var user = evidence == null ? null : await db.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == id);
        if (user == null) return Fail(404, "Bu rapor yok veya herkese açık değil.");
        return Content(WebJson.Write(WebStateBuilder.ReportOf(evidence!, user, id.ToString())), "application/json", Encoding.UTF8);
    }

    // ---------------------------------------------------------------- İlanlar

    [Authorize(Roles = Company)]
    [HttpPost("jobs")]
    public async Task<IActionResult> PublishJob(JobRequest req)
    {
        var title = Clip(req.Title, 160);
        var stack = Clip(req.Stack, 25, 40).DistinctBy(s => s.ToLowerInvariant()).ToList();
        if (title.Length < 3 || stack.Count == 0) return Fail(400, "Pozisyon adı ve en az bir teknoloji gerekli.");
        var company = await db.Users.FindAsync(UserId);
        if (company == null) return Unauthorized();

        var job = new JobPosting
        {
            CompanyId = company.Id, CompanyName = company.FullName, Title = title, Location = Clip(req.Location, 160),
            Summary = Clip(req.Summary, 3000), RequiredStack = stack,
        };
        var extra = new WebJobDetail
        {
            JobPostingId = job.Id,
            DetailsJson = WebJson.Write(new JobDetails(
                Clip(req.Team, 160), Clip(req.About, 3000), Clip(req.Seniority, 40), Clip(req.WorkMode, 40), Clip(req.Employment, 40),
                Clip(req.Salary, 120), Clip(req.Education, 200), Clip(req.Expectations, 30, 500), Clip(req.Conditions, 30, 500), Clip(req.Benefits, 30, 120))),
        };
        if (req.Weights != null) SetWeights(extra, req.Weights);
        db.JobPostings.Add(job);
        db.WebJobDetails.Add(extra);
        // Haber, web'de tarama yapmış geliştiricilere gider.
        var now = WebStateBuilder.Now();
        foreach (var developer in await db.WebEvidence.Select(e => e.UserId).ToListAsync())
            db.WebNotices.Add(new WebNotice { UserId = developer, Kind = "newJob", JobId = job.Id, At = now });
        await db.SaveChangesAsync();
        return Ok(new { id = job.Id });
    }

    private static void SetWeights(WebJobDetail d, WeightsRequest w)
    {
        d.LangWeight = Math.Clamp(w.Lang, 0, 100);
        d.ArchWeight = Math.Clamp(w.Arch, 0, 100);
        d.ActWeight = Math.Clamp(w.Act, 0, 100);
    }

    [Authorize(Roles = Company)]
    [HttpPut("jobs/{id:guid}/weights")]
    public async Task<IActionResult> Weights(Guid id, WeightsRequest req)
    {
        if (!await db.JobPostings.AnyAsync(j => j.Id == id && j.CompanyId == UserId)) return Fail(404, "İlan bulunamadı.");
        var extra = await db.WebJobDetails.FindAsync(id);
        if (extra == null) db.WebJobDetails.Add(extra = new WebJobDetail { JobPostingId = id });
        SetWeights(extra, req);
        await db.SaveChangesAsync();
        return NoContent();
    }

    /// <summary>Mobildeki kısa listeyle ortaktır.</summary>
    [HttpPut("saved/{targetId:guid}")]
    public async Task<IActionResult> Saved(Guid targetId, SavedRequest req)
    {
        var id = targetId.ToString();
        var isCompany = User.IsInRole(Company);
        var rows = await db.ShortlistEntries.Where(s => s.UserId == UserId && s.TargetId == id).ToListAsync();
        if (!req.On) db.ShortlistEntries.RemoveRange(rows);
        else if (rows.Count == 0)
        {
            var target = isCompany
                ? await db.Users.Where(u => u.Id == targetId && u.Role == UserRole.Developer).Select(u => new { Name = u.FullName, Role = u.RoleTitle ?? "" }).FirstOrDefaultAsync()
                : await db.JobPostings.Where(j => j.Id == targetId).Select(j => new { Name = j.CompanyName, Role = j.Title }).FirstOrDefaultAsync();
            if (target == null) return Fail(404, "Kayıt bulunamadı.");
            db.ShortlistEntries.Add(new ShortlistEntry { UserId = UserId, TargetId = id, TargetName = target.Name, TargetRole = target.Role, IsCompanyAction = isCompany });
        }
        await db.SaveChangesAsync();
        return NoContent();
    }

    // ---------------------------------------------------------------- Başvuru ve mülakat

    [Authorize(Roles = Developer)]
    [HttpPost("jobs/{id:guid}/apply")]
    public async Task<IActionResult> Apply(Guid id)
    {
        var job = await db.JobPostings.FindAsync(id);
        var me = await db.Users.FindAsync(UserId);
        if (job == null || me == null) return Fail(404, "İlan bulunamadı.");
        var evidence = await db.WebEvidence.FindAsync(UserId);
        if (evidence == null) return Fail(409, "Başvurmadan önce GitHub hesabını tara.");
        if (await db.JobApplications.AnyAsync(a => a.JobPostingId == id && a.DeveloperId == UserId)) return Fail(409, "Bu ilana zaten başvurdun.");

        var weights = await db.WebJobDetails.FindAsync(id) ?? new WebJobDetail();
        db.JobApplications.Add(new JobApplication
        {
            JobPostingId = id, DeveloperId = me.Id, CompanyId = job.CompanyId, CompanyName = job.CompanyName, JobTitle = job.Title, DeveloperName = me.FullName,
            MatchScore = ProfileBuilder.MatchScore(WebJson.Read<EvidenceReport>(evidence.ReportJson), job.RequiredStack, weights.LangWeight, weights.ArchWeight, weights.ActWeight),
        });
        db.WebNotices.Add(new WebNotice { UserId = job.CompanyId, Kind = "applied", CandidateId = me.Id, JobId = id, At = WebStateBuilder.Now() });
        try
        {
            await db.SaveChangesAsync();
        }
        catch (DbUpdateException)
        {
            return Fail(409, "Bu ilana zaten başvurdun."); // Aynı anda ikinci istek.
        }
        return NoContent();
    }

    /// <summary>Başvuru yalnızca iki tarafına açılır.</summary>
    private Task<JobApplication?> MyApplication(Guid id)
    {
        var company = User.IsInRole(Company);
        return db.JobApplications.FirstOrDefaultAsync(a => a.Id == id && (company ? a.CompanyId : a.DeveloperId) == UserId);
    }

    private void Notify(JobApplication app, string kind, string? stage = null) =>
        db.WebNotices.Add(new WebNotice { UserId = app.DeveloperId, Kind = kind, JobId = app.JobPostingId, Stage = stage, At = WebStateBuilder.Now() });

    private async Task RemoveInvite(WebInterview interview)
    {
        if (interview.InviteId is { } id && await db.InterviewInvites.FindAsync(id) is { } invite) db.InterviewInvites.Remove(invite);
        interview.InviteId = null;
    }

    /// <summary>Mülakat aşamasına yalnızca davetle geçilir.</summary>
    [Authorize(Roles = Company)]
    [HttpPut("applications/{id:guid}/stage")]
    public async Task<IActionResult> Stage(Guid id, StageRequest req)
    {
        ApplicationStatus? next = req.Stage switch
        {
            "applied" => ApplicationStatus.Applied, "reviewing" => ApplicationStatus.UnderReview, "offer" => ApplicationStatus.Offer, _ => null,
        };
        if (next == null) return Fail(400, "Geçersiz aşama.");
        var app = await MyApplication(id);
        if (app == null) return Fail(404, "Başvuru bulunamadı.");
        if (app.Status == next) return NoContent();

        var interview = await db.WebInterviews.FindAsync(id);
        var cancelled = next != ApplicationStatus.Offer && interview is { Declined: false };
        if (next != ApplicationStatus.Offer && interview != null)
        {
            await RemoveInvite(interview);
            db.WebInterviews.Remove(interview);
        }
        app.Status = next.Value;
        app.UpdatedAt = DateTime.UtcNow;
        Notify(app, cancelled ? "cancelled" : "stage", cancelled ? null : req.Stage);
        await db.SaveChangesAsync();
        return NoContent();
    }

    /// <summary>Mobil saatleri düz metin olarak gösterir; Türkiye saatiyle yazılır.</summary>
    private static string SlotText(long ms) =>
        TimeZoneInfo.ConvertTime(DateTimeOffset.FromUnixTimeMilliseconds(ms), Istanbul).ToString("d MMMM yyyy dddd HH:mm", Turkish);

    [Authorize(Roles = Company)]
    [HttpPost("applications/{id:guid}/invite")]
    public async Task<IActionResult> Invite(Guid id, InviteRequest req)
    {
        var now = WebStateBuilder.Now();
        var slots = (req.Slots ?? []).Where(s => s > now && s < now + 366L * 86_400_000).DistinctBy(s => s / 60_000).Order().Take(10).ToList();
        if (slots.Count == 0) return Fail(400, "En az bir ileri tarihli saat gerekli.");
        var app = await MyApplication(id);
        if (app == null) return Fail(404, "Başvuru bulunamadı.");
        if ((await states.Confirmed([UserId])).Any(t => t.ApplicationId == id)) return Fail(409, "Bu adayın mülakat saati zaten kesinleşti.");

        var invite = new InterviewInvite
        {
            CompanyId = app.CompanyId, DeveloperId = app.DeveloperId, CompanyName = app.CompanyName, CandidateName = app.DeveloperName, RoleTitle = app.JobTitle,
            AvailableSlots = slots.Select(SlotText).ToList(),
        };
        var interview = await db.WebInterviews.FindAsync(id);
        if (interview == null) db.WebInterviews.Add(interview = new WebInterview { ApplicationId = id });
        await RemoveInvite(interview);
        interview.InviteId = invite.Id;
        interview.Slots = slots;
        interview.Note = Clip(req.Note, 1000);
        interview.Declined = false;
        interview.Confirmed = null;
        db.InterviewInvites.Add(invite);
        app.Status = ApplicationStatus.Interview;
        app.UpdatedAt = DateTime.UtcNow;
        Notify(app, "invited");
        await db.SaveChangesAsync();
        return NoContent();
    }

    /// <summary>Saat bu arada dolduysa 409 döner.</summary>
    [Authorize(Roles = Developer)]
    [HttpPost("applications/{id:guid}/choose")]
    public async Task<IActionResult> Choose(Guid id, SlotRequest req)
    {
        var app = await MyApplication(id);
        if (app == null) return Fail(404, "Başvuru bulunamadı.");
        await SlotLock.WaitAsync();
        try
        {
            var interview = await db.WebInterviews.AsNoTracking().FirstOrDefaultAsync(i => i.ApplicationId == id && !i.Declined);
            var invite = interview?.InviteId == null ? null : await db.InterviewInvites.FindAsync(interview.InviteId);
            var index = interview?.Slots.IndexOf(req.Slot) ?? -1;
            if (invite is not { SelectedSlot: null } || index < 0 || req.Slot < WebStateBuilder.Now()) return Fail(409, "Bu saat artık seçilemiyor.");
            if ((await states.Confirmed([app.CompanyId])).Any(t => t.Slot == req.Slot)) return Fail(409, "Bu saat az önce doldu.");
            invite.SelectedSlot = invite.AvailableSlots[index];
            await db.SaveChangesAsync();
        }
        finally
        {
            SlotLock.Release();
        }
        await states.Announce(app, req.Slot);
        return NoContent();
    }

    [Authorize(Roles = Developer)]
    [HttpPost("applications/{id:guid}/decline")]
    public async Task<IActionResult> Decline(Guid id)
    {
        var app = await MyApplication(id);
        var interview = app == null ? null : await db.WebInterviews.FindAsync(id);
        if (app == null || interview is not { Declined: false, Confirmed: null }) return Fail(409, "Yanıtlanacak bir davet yok.");
        if ((await states.Confirmed([app.CompanyId])).Any(t => t.ApplicationId == id)) return Fail(409, "Bu davetin saati seçilmiş.");
        await RemoveInvite(interview);
        interview.Declined = true;
        db.WebNotices.Add(new WebNotice { UserId = app.CompanyId, Kind = "declined", CandidateId = app.DeveloperId, JobId = app.JobPostingId, At = WebStateBuilder.Now() });
        await db.SaveChangesAsync();
        return NoContent();
    }

    // ---------------------------------------------------------------- Mesaj, not, bildirim

    [HttpPost("applications/{id:guid}/messages")]
    public async Task<IActionResult> Send(Guid id, TextRequest req)
    {
        var text = Clip(req.Text, 4000);
        if (text == "") return Fail(400, "Mesaj boş.");
        if (await MyApplication(id) == null) return Fail(404, "Başvuru bulunamadı.");
        db.WebMessages.Add(new WebMessage { ApplicationId = id, FromCompany = User.IsInRole(Company), Text = text, At = WebStateBuilder.Now() });
        await db.SaveChangesAsync();
        return NoContent();
    }

    /// <summary>Karşı tarafın yazdıklarını okunmuş sayar.</summary>
    [HttpPost("applications/{id:guid}/read")]
    public async Task<IActionResult> ReadThread(Guid id)
    {
        if (await MyApplication(id) == null) return Fail(404, "Başvuru bulunamadı.");
        var company = User.IsInRole(Company);
        await db.WebMessages.Where(m => m.ApplicationId == id && m.FromCompany != company && !m.Read).ExecuteUpdateAsync(u => u.SetProperty(m => m.Read, true));
        return NoContent();
    }

    [Authorize(Roles = Company)]
    [HttpPost("notes")]
    public async Task<IActionResult> AddNote(NoteRequest req)
    {
        var text = Clip(req.Text, 2000);
        if (text == "") return Fail(400, "Not boş.");
        if (!await db.JobApplications.AnyAsync(a => a.CompanyId == UserId && a.DeveloperId == req.CandidateId)) return Fail(404, "Aday bulunamadı.");
        db.WebNotes.Add(new WebNote { CompanyId = UserId, CandidateId = req.CandidateId, Text = text, At = WebStateBuilder.Now() });
        await db.SaveChangesAsync();
        return NoContent();
    }

    [Authorize(Roles = Company)]
    [HttpDelete("notes/{id:guid}")]
    public async Task<IActionResult> RemoveNote(Guid id)
    {
        await db.WebNotes.Where(n => n.Id == id && n.CompanyId == UserId).ExecuteDeleteAsync();
        return NoContent();
    }

    [HttpPost("notices/read")]
    public async Task<IActionResult> ReadNotices(NoticesRequest req)
    {
        await db.WebNotices.Where(n => n.UserId == UserId && !n.Read && (req.Id == null || n.Id == req.Id)).ExecuteUpdateAsync(u => u.SetProperty(n => n.Read, true));
        return NoContent();
    }

    // ---------------------------------------------------------------- Kanıt taraması

    /// <summary>
    /// Taramayı sunucu yapar; tarayıcı kanıt gönderemez. CV dosyası gelmez,
    /// yalnızca kullanıcının tarayıcısında çıkarılan iddialar gelir.
    /// </summary>
    [Authorize(Roles = Developer)]
    [HttpPost("scan")]
    public async Task<IActionResult> StartScan(ScanRequest req)
    {
        if (!req.Consent) return Fail(400, "Taramak için izin vermen gerekiyor.");
        var github = (req.Github ?? "").Trim();
        if (!GitHubName().IsMatch(github)) return Fail(400, "Geçerli bir GitHub kullanıcı adı gir.");
        var claims = (req.Claims ?? []).Take(40)
            .Select(c => new CvClaim(Clip(c.Text, 200), (c.Skills ?? []).Where(s => SkillCatalogue.Find(s)?.Name == s).Distinct().Take(20).ToList(), c.Closed == true ? true : null))
            .Where(c => c.Text != "")
            .ToList();

        var scan = await db.WebScans.FindAsync(UserId);
        if (scan == null) db.WebScans.Add(scan = new WebScan { UserId = UserId });
        scan.GitHub = github;
        scan.CvName = Clip(req.CvName, 200);
        scan.ClaimsJson = WebJson.Write(claims);
        await Queue(scan);
        return NoContent();
    }

    private async Task Queue(WebScan scan)
    {
        scan.StartedAt = Math.Max(WebStateBuilder.Now(), scan.StartedAt + 1);
        scan.Stage = "queued";
        scan.Percent = 0;
        scan.LogJson = "[]";
        scan.Error = null;
        scan.ResetAt = null;
        await db.SaveChangesAsync();
        scans.Enqueue(new EvidenceScanItem(scan.UserId, scan.StartedAt));
    }

    [Authorize(Roles = Developer)]
    [HttpPost("scan/retry")]
    public async Task<IActionResult> RetryScan()
    {
        var scan = await db.WebScans.FindAsync(UserId);
        if (scan?.Error != null) await Queue(scan);
        return NoContent();
    }

    [Authorize(Roles = Developer)]
    [HttpDelete("scan")]
    public async Task<IActionResult> CancelScan()
    {
        await db.WebScans.Where(s => s.UserId == UserId).ExecuteDeleteAsync();
        return NoContent();
    }

    [Authorize(Roles = Developer)]
    [HttpPut("public")]
    public async Task<IActionResult> SetPublic(PublicRequest req)
    {
        await db.WebEvidence.Where(e => e.UserId == UserId).ExecuteUpdateAsync(u => u.SetProperty(e => e.IsPublic, req.On));
        return NoContent();
    }
}
