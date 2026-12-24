using System.Security.Claims;
using DevMatch.Api.Data;
using DevMatch.Api.Entities;
using DevMatch.Api.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace DevMatch.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
[Authorize]
public class ApplicationsController : ControllerBase
{
    private readonly AppDbContext _db;

    public ApplicationsController(AppDbContext db)
    {
        _db = db;
    }

    public record CreateApplicationRequest(Guid JobPostingId);
    public record UpdateApplicationStatusRequest(ApplicationStatus Status);

    // Geliştirici ilana başvurur
    [HttpPost]
    public async Task<IActionResult> Apply([FromBody] CreateApplicationRequest req)
    {
        var claimId = User.FindFirstValue(ClaimTypes.NameIdentifier);
        var role = User.FindFirstValue(ClaimTypes.Role);
        if (!Guid.TryParse(claimId, out var devId))
            return Unauthorized();

        if (!string.Equals(role, "Developer", StringComparison.OrdinalIgnoreCase))
            return Forbid();

        var job = await _db.JobPostings.FindAsync(req.JobPostingId);
        if (job == null)
            return NotFound(new { message = "İlan bulunamadı." });

        var alreadyApplied = await _db.JobApplications
            .AnyAsync(a => a.JobPostingId == req.JobPostingId && a.DeveloperId == devId);
        if (alreadyApplied)
            return BadRequest(new { message = "Bu ilana zaten başvurdunuz." });

        var dev = await _db.Users.FindAsync(devId);
        var devStack = dev?.TopStack ?? new List<string>();
        var required = job.RequiredStack ?? new List<string>();

        int matchScore = required.Count == 0
            ? 75
            : (int)Math.Round(
                (double)required.Count(r => devStack.Any(d => d.Equals(r, StringComparison.OrdinalIgnoreCase)))
                / required.Count * 100);

        var app = new JobApplication
        {
            JobPostingId = job.Id,
            DeveloperId = devId,
            CompanyId = job.CompanyId,
            CompanyName = job.CompanyName,
            JobTitle = job.Title,
            DeveloperName = dev?.FullName ?? "Geliştirici",
            Status = ApplicationStatus.Applied,
            MatchScore = Math.Clamp(matchScore, 35, 99)
        };

        _db.JobApplications.Add(app);
        // Şirket, mobilden gelen başvurunun bildirimini sitede de görür.
        _db.WebNotices.Add(new WebNotice { UserId = job.CompanyId, Kind = "applied", CandidateId = devId, JobId = job.Id, At = WebStateBuilder.Now() });
        await _db.SaveChangesAsync();

        return Ok(app);
    }

    // Geliştirici kendi başvurularını görür
    [HttpGet("my")]
    public async Task<IActionResult> GetMyApplications()
    {
        var claimId = User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (!Guid.TryParse(claimId, out var devId))
            return Unauthorized();

        var list = await _db.JobApplications
            .Where(a => a.DeveloperId == devId)
            .OrderByDescending(a => a.CreatedAt)
            .ToListAsync();

        return Ok(list);
    }

    // Şirket kendi ilanlarına gelen başvuruları görür
    [HttpGet("company")]
    public async Task<IActionResult> GetCompanyApplications()
    {
        var claimId = User.FindFirstValue(ClaimTypes.NameIdentifier);
        var role = User.FindFirstValue(ClaimTypes.Role);
        if (!Guid.TryParse(claimId, out var companyId))
            return Unauthorized();

        if (!string.Equals(role, "Company", StringComparison.OrdinalIgnoreCase))
            return Forbid();

        var list = await _db.JobApplications
            .Where(a => a.CompanyId == companyId)
            .OrderByDescending(a => a.CreatedAt)
            .ToListAsync();

        return Ok(list);
    }

    // Şirket başvuru durumunu günceller
    [HttpPatch("{id:guid}/status")]
    public async Task<IActionResult> UpdateStatus(Guid id, [FromBody] UpdateApplicationStatusRequest req)
    {
        var claimId = User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (!Guid.TryParse(claimId, out var companyId))
            return Unauthorized();

        var app = await _db.JobApplications.FirstOrDefaultAsync(a => a.Id == id && a.CompanyId == companyId);
        if (app == null)
            return NotFound(new { message = "Başvuru bulunamadı." });

        app.Status = req.Status;
        app.UpdatedAt = DateTime.UtcNow;
        await _db.SaveChangesAsync();

        return Ok(app);
    }
}