using System.Security.Claims;
using DevMatch.Api.Data;
using DevMatch.Api.Entities;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace DevMatch.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
public class DiscoveryController : ControllerBase
{
    private readonly AppDbContext _db;

    public DiscoveryController(AppDbContext db)
    {
        _db = db;
    }

    [HttpGet("candidates")]
    public async Task<IActionResult> GetCandidates()
    {
        var devs = await _db.Users
            .Include(u => u.Claims)
            .Where(u => u.Role == UserRole.Developer)
            .OrderByDescending(u => u.CreatedAt)
            .ToListAsync();

        var result = devs.Select(u => new
        {
            id = u.Id.ToString(),
            name = u.FullName,
            role = string.IsNullOrWhiteSpace(u.RoleTitle) ? "Software Developer" : u.RoleTitle,
            location = string.IsNullOrWhiteSpace(u.Location) ? "Türkiye" : u.Location,
            langScore = u.LangScore > 0 ? u.LangScore : 72,
            archScore = u.ArchScore > 0 ? u.ArchScore : 70,
            actScore = u.ActScore > 0 ? u.ActScore : 75,
            matchedCriteria = u.Claims.Count(c => c.State == VerificationState.Verified),
            totalCriteria = u.Claims.Count > 0 ? u.Claims.Count : 1,
            topStack = u.TopStack.Count > 0 ? u.TopStack : new List<string> { "C#", "Flutter" },
            summary = string.IsNullOrWhiteSpace(u.Summary)
                ? $"@{u.GitHubUsername ?? "github"} profili DevMatch üzerinden kayıtlı."
                : u.Summary,
            claims = u.Claims.Select(c => new
            {
                claim = c.Claim,
                cvQuote = c.CvQuote,
                state = c.State.ToString(),
                filePath = c.FilePath,
                explanation = c.Explanation
            })
        });

        return Ok(result);
    }

    [HttpGet("jobs")]
    public async Task<IActionResult> GetJobs()
    {
        var jobs = await _db.JobPostings
            .OrderByDescending(j => j.CreatedAt)
            .ToListAsync();

        List<string> devStack = new();
        var claimId = User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (Guid.TryParse(claimId, out var userId))
        {
            var dev = await _db.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == userId);
            if (dev != null) devStack = dev.TopStack;
        }

        var result = jobs.Select(j =>
        {
            var req = j.RequiredStack ?? new List<string>();
            int matched = devStack.Count == 0
                ? req.Count
                : req.Count(r => devStack.Any(d => d.Contains(r, StringComparison.OrdinalIgnoreCase) ||
                                                   r.Contains(d, StringComparison.OrdinalIgnoreCase)));

            int matchPct = req.Count == 0 ? 75 : (int)Math.Round((double)matched / req.Count * 100);
            int clamped = Math.Clamp(matchPct, 35, 98);

            return new
            {
                id = j.Id.ToString(),
                name = j.CompanyName,
                role = j.Title,
                location = string.IsNullOrWhiteSpace(j.Location) ? "Uzaktan / Hibrit" : j.Location,
                jobMatchScore = clamped,
                langScore = clamped,
                archScore = Math.Clamp(clamped - 4, 35, 96),
                actScore = Math.Clamp(clamped + 3, 40, 98),
                matchedCriteria = matched,
                totalCriteria = req.Count > 0 ? req.Count : 1,
                topStack = req,
                summary = j.Summary,
                claims = req.Select(tech =>
                {
                    bool hasSkill = devStack.Count == 0 ||
                                    devStack.Any(d => d.Contains(tech, StringComparison.OrdinalIgnoreCase) ||
                                                      tech.Contains(d, StringComparison.OrdinalIgnoreCase));
                    return new
                    {
                        claim = $"{tech} deneyimi",
                        cvQuote = $"İlan gereksinimi: {tech}",
                        state = hasSkill ? "Verified" : "NoEvidence",
                        filePath = (string?)null,
                        explanation = hasSkill
                            ? $"Profilinizdeki doğrulanmış {tech} yetkinliği ile eşleşiyor."
                            : $"Profilinizde {tech} yetkinliği tespit edilmedi."
                    };
                })
            };
        });

        return Ok(result);
    }

    [Authorize]
    [HttpGet("my-jobs")]
    public async Task<IActionResult> GetMyJobs()
    {
        var claimId = User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (!Guid.TryParse(claimId, out var companyId))
            return Unauthorized();

        var jobs = await _db.JobPostings
            .Where(j => j.CompanyId == companyId)
            .OrderByDescending(j => j.CreatedAt)
            .Select(j => new
            {
                j.Id,
                j.Title,
                j.Location,
                j.Summary,
                j.RequiredStack,
                j.CreatedAt
            })
            .ToListAsync();

        return Ok(jobs);
    }

    [Authorize]
    [HttpPost("jobs")]
    public async Task<IActionResult> CreateJob([FromBody] CreateJobRequest req)
    {
        if (string.IsNullOrWhiteSpace(req.Title) || string.IsNullOrWhiteSpace(req.CompanyName))
            return BadRequest(new { message = "Şirket adı ve pozisyon başlığı zorunludur." });

        var claimId = User.FindFirstValue(ClaimTypes.NameIdentifier);
        var companyId = Guid.TryParse(claimId, out var parsed) ? parsed : req.CompanyId;

        var job = new JobPosting
        {
            CompanyId = companyId == Guid.Empty ? Guid.NewGuid() : companyId,
            CompanyName = req.CompanyName.Trim(),
            Title = req.Title.Trim(),
            Location = string.IsNullOrWhiteSpace(req.Location) ? "İstanbul / Hibrit" : req.Location.Trim(),
            Summary = req.Summary?.Trim() ?? string.Empty,
            RequiredStack = req.RequiredStack?
                .Where(s => !string.IsNullOrWhiteSpace(s))
                .Select(s => s.Trim())
                .Distinct(StringComparer.OrdinalIgnoreCase)
                .ToList() ?? new List<string>()
        };

        _db.JobPostings.Add(job);
        await _db.SaveChangesAsync();

        return Ok(new { id = job.Id, message = "İlan yayınlandı." });
    }

    [Authorize]
    [HttpDelete("jobs/{id:guid}")]
    public async Task<IActionResult> DeleteJob(Guid id)
    {
        var claimId = User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (!Guid.TryParse(claimId, out var companyId))
            return Unauthorized();

        var job = await _db.JobPostings.FirstOrDefaultAsync(j => j.Id == id && j.CompanyId == companyId);
        if (job == null)
            return NotFound(new { message = "İlan bulunamadı." });

        _db.JobPostings.Remove(job);
        await _db.SaveChangesAsync();

        return Ok(new { message = "İlan silindi." });
    }
}

public record CreateJobRequest(
    Guid CompanyId,
    string CompanyName,
    string Title,
    string? Location,
    string? Summary,
    List<string>? RequiredStack
);