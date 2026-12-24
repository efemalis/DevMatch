using DevMatch.Api.Data;
using DevMatch.Api.Entities;
using DevMatch.Api.Services.Evidence;
using Microsoft.EntityFrameworkCore;

namespace DevMatch.Api.Services;

/// <summary>İlan formunun, ortak JobPosting tablosunda karşılığı olmayan alanları.</summary>
public record JobDetails(
    string? Team, string? About, string? Seniority, string? WorkMode, string? Employment, string? Salary, string? Education,
    List<string>? Expectations, List<string>? Conditions, List<string>? Benefits);

/// <summary>
/// Girişli kullanıcının görebileceği bütün kayıtları web'deki `Db` biçiminde
/// toplar. Şirket yalnızca kendi ilanlarını ve onlara başvuranları, geliştirici
/// yalnızca kendi başvurularını görür.
/// </summary>
public class WebStateBuilder(AppDbContext db)
{
    public const string Me = "me";

    public static long Ms(DateTime utc) => new DateTimeOffset(DateTime.SpecifyKind(utc, DateTimeKind.Utc)).ToUnixTimeMilliseconds();
    public static long Now() => DateTimeOffset.UtcNow.ToUnixTimeMilliseconds();

    public static string StageOf(ApplicationStatus s) => s switch
    {
        ApplicationStatus.UnderReview => "reviewing",
        ApplicationStatus.Interview => "interview",
        ApplicationStatus.Offer => "offer",
        _ => "applied",
    };

    public async Task<object> Build(User user)
    {
        var company = user.Role == UserRole.Company;
        var jobs = await db.JobPostings.AsNoTracking().Where(j => !company || j.CompanyId == user.Id).OrderByDescending(j => j.CreatedAt).ToListAsync();
        var jobIds = jobs.Select(j => j.Id).ToHashSet();
        var details = await db.WebJobDetails.AsNoTracking().Where(d => jobIds.Contains(d.JobPostingId)).ToDictionaryAsync(d => d.JobPostingId);

        // Web'de "reddedildi" aşaması yok; başka bir yerden reddedilen başvuru listelenmez.
        var apps = (await db.JobApplications.AsNoTracking()
                .Where(a => (company ? a.CompanyId : a.DeveloperId) == user.Id && a.Status != ApplicationStatus.Rejected)
                .OrderByDescending(a => a.CreatedAt).ToListAsync())
            .Where(a => jobIds.Contains(a.JobPostingId)).ToList();
        var interviews = await Interviews(apps);
        var appIds = apps.Select(a => a.Id).ToList();
        var messages = await db.WebMessages.AsNoTracking().Where(m => appIds.Contains(m.ApplicationId)).OrderBy(m => m.At).ToListAsync();
        var notices = await db.WebNotices.AsNoTracking().Where(n => n.UserId == user.Id).OrderByDescending(n => n.At).Take(40).ToListAsync();
        var saved = await db.ShortlistEntries.AsNoTracking().Where(s => s.UserId == user.Id).OrderBy(s => s.CreatedAt).Select(s => s.TargetId.ToLower()).ToListAsync();
        var notes = company
            ? await db.WebNotes.AsNoTracking().Where(n => n.CompanyId == user.Id).OrderByDescending(n => n.At).ToListAsync()
            : [];
        var evidence = company ? null : await db.WebEvidence.AsNoTracking().FirstOrDefaultAsync(e => e.UserId == user.Id);

        return new
        {
            version = 2,
            account = new { id = user.Id, name = user.FullName, role = company ? "company" : "candidate", github = user.GitHubUsername ?? "" },
            jobs = jobs.Select(j => JobOf(j, details.GetValueOrDefault(j.Id), company)),
            applications = apps.Select(a => new
            {
                id = a.Id,
                jobId = a.JobPostingId,
                candidateId = company ? a.DeveloperId.ToString() : Me,
                stage = StageOf(a.Status),
                createdAt = Ms(a.CreatedAt),
                interview = interviews.GetValueOrDefault(a.Id),
            }),
            candidates = company ? await Candidates(apps.Select(a => a.DeveloperId).Distinct().ToList()) : [],
            savedCandidates = company ? saved : [],
            savedJobs = company ? [] : saved,
            notices = notices.Select(n => new
            {
                id = n.Id, to = company ? "company" : "candidate", kind = n.Kind, candidateId = n.CandidateId, jobId = n.JobId,
                stage = n.Stage, slot = n.Slot, at = n.At, read = n.Read,
            }),
            notes = notes.Select(n => new { id = n.Id, candidateId = n.CandidateId, text = n.Text, at = n.At }),
            messages = messages.Select(m => new { id = m.Id, appId = m.ApplicationId, from = m.FromCompany ? "company" : "candidate", text = m.Text, at = m.At, read = m.Read }),
            scan = company ? null : await ScanOf(user.Id, evidence),
            publicProfile = evidence?.IsPublic ?? false,
            profile = evidence == null ? null : ReportOf(evidence, user, Me),
        };
    }

    private static object JobOf(JobPosting j, WebJobDetail? extra, bool owned)
    {
        var d = extra == null ? null : WebJson.Read<JobDetails>(extra.DetailsJson);
        return new
        {
            id = j.Id, title = j.Title, company = j.CompanyName, location = j.Location, summary = j.Summary, stack = j.RequiredStack,
            createdAt = Ms(j.CreatedAt), owned,
            team = d?.Team ?? "", about = d?.About ?? "", seniority = d?.Seniority ?? "", workMode = d?.WorkMode ?? "",
            employment = d?.Employment ?? "", salary = d?.Salary ?? "", education = d?.Education ?? "",
            expectations = d?.Expectations ?? [], conditions = d?.Conditions ?? [], benefits = d?.Benefits ?? [],
            weights = new { lang = extra?.LangWeight ?? 45, arch = extra?.ArchWeight ?? 30, act = extra?.ActWeight ?? 25 },
        };
    }

    /// <summary>Raporda GitHub'daki ad yerine hesabın adı görünür.</summary>
    public static EvidenceReport ReportOf(WebEvidence e, User user, string id) =>
        WebJson.Read<EvidenceReport>(e.ReportJson) with { Id = id, Name = user.FullName };

    private async Task<List<EvidenceReport>> Candidates(List<Guid> ids)
    {
        var users = await db.Users.AsNoTracking().Where(u => ids.Contains(u.Id)).OrderBy(u => u.Id).ToListAsync();
        var evidence = await db.WebEvidence.AsNoTracking().Where(e => ids.Contains(e.UserId)).ToDictionaryAsync(e => e.UserId);
        return users.Select(u => evidence.TryGetValue(u.Id, out var e)
            ? ReportOf(e, u, u.Id.ToString())
            : new EvidenceReport { Id = u.Id.ToString(), Name = u.FullName, Title = u.RoleTitle ?? "Developer", Location = u.Location ?? "", Github = u.GitHubUsername ?? "", Bio = u.Summary ?? "" }).ToList();
    }

    private async Task<object?> ScanOf(Guid userId, WebEvidence? done)
    {
        object? finished = done == null ? null : new
        {
            github = done.GitHub, cvName = done.CvName, startedAt = done.StartedAt, done = true, live = true, log = WebJson.Read<List<string>>(done.LogJson),
        };
        var scan = await db.WebScans.AsNoTracking().FirstOrDefaultAsync(s => s.UserId == userId);
        if (scan == null) return finished;
        return new
        {
            github = scan.GitHub, cvName = scan.CvName, startedAt = scan.StartedAt, done = false, live = true,
            stage = scan.Stage, percent = scan.Percent, log = WebJson.Read<List<string>>(scan.LogJson),
            error = scan.Error == null ? null : new { code = scan.Error, resetAt = scan.ResetAt },
            previous = finished,
        };
    }

    private async Task<Dictionary<Guid, object>> Interviews(List<JobApplication> apps)
    {
        var companies = apps.Select(a => a.CompanyId).Distinct().ToList();
        var taken = await Confirmed(companies);
        var ids = apps.Select(a => a.Id).ToList();
        var rows = await db.WebInterviews.AsNoTracking().Where(i => ids.Contains(i.ApplicationId)).ToListAsync();
        var result = new Dictionary<Guid, object>();
        foreach (var row in rows)
        {
            var app = apps.First(a => a.Id == row.ApplicationId);
            var chosen = row.Confirmed ?? taken.FirstOrDefault(t => t.ApplicationId == row.ApplicationId)?.Slot;
            if (row.Confirmed == null && chosen != null) await Announce(app, chosen.Value);
            result[row.ApplicationId] = new
            {
                status = row.Declined ? "declined" : chosen != null ? "confirmed" : "proposed",
                slots = row.Slots,
                note = row.Note,
                chosen,
                // Adaya yalnızca dolu saatler bildirilir, kiminle dolduğu değil.
                busy = taken.Where(t => t.CompanyId == app.CompanyId && t.ApplicationId != app.Id && row.Slots.Contains(t.Slot)).Select(t => t.Slot).Distinct().Order(),
            };
        }
        return result;
    }

    public record TakenSlot(Guid CompanyId, Guid ApplicationId, long Slot);

    /// <summary>Şirketlerin kesinleşmiş saatleri; mobilde seçilenler de sayılır.</summary>
    public async Task<List<TakenSlot>> Confirmed(List<Guid> companies)
    {
        var rows = await (
            from i in db.WebInterviews.AsNoTracking()
            join a in db.JobApplications on i.ApplicationId equals a.Id
            join v in db.InterviewInvites on i.InviteId equals v.Id
            where companies.Contains(a.CompanyId) && !i.Declined && v.SelectedSlot != null
            select new { a.CompanyId, i.ApplicationId, i.Slots, v.AvailableSlots, v.SelectedSlot }).ToListAsync();
        return rows
            .Select(r => (r, Index: r.AvailableSlots.IndexOf(r.SelectedSlot!)))
            .Where(x => x.Index >= 0 && x.Index < x.r.Slots.Count)
            .Select(x => new TakenSlot(x.r.CompanyId, x.r.ApplicationId, x.r.Slots[x.Index]))
            .ToList();
    }

    /// <summary>Kesinleşen saati şirkete bir kez bildirir.</summary>
    public async Task Announce(JobApplication app, long slot)
    {
        var first = await db.WebInterviews.Where(i => i.ApplicationId == app.Id && i.Confirmed == null)
            .ExecuteUpdateAsync(u => u.SetProperty(i => i.Confirmed, slot));
        if (first == 0) return;
        db.WebNotices.Add(new WebNotice { UserId = app.CompanyId, Kind = "confirmed", CandidateId = app.DeveloperId, JobId = app.JobPostingId, Slot = slot, At = Now() });
        await db.SaveChangesAsync();
    }
}
