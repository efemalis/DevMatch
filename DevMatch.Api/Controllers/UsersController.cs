using System.Security.Claims;
using DevMatch.Api.Data;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace DevMatch.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
public class UsersController : ControllerBase
{
    private readonly AppDbContext _db;

    public UsersController(AppDbContext db)
    {
        _db = db;
    }

    [HttpGet("{id:guid}")]
    public async Task<IActionResult> GetProfile(Guid id)
    {
        var user = await _db.Users
            .Include(u => u.Claims)
            .FirstOrDefaultAsync(u => u.Id == id);

        if (user == null)
            return NotFound(new { message = "Kullanıcı bulunamadı." });

        var activeJobsCount = await _db.JobPostings.CountAsync(j => j.CompanyId == id);
        var shortlistCount = await _db.ShortlistEntries.CountAsync(s => s.UserId == id);
        var analysisCount = await _db.AnalysisJobs.CountAsync(a => a.UserId == id);

        int totalScore = (user.LangScore + user.ArchScore + user.ActScore) > 0
            ? (int)Math.Round(user.LangScore * 0.45 + user.ArchScore * 0.30 + user.ActScore * 0.25)
            : 0;

        return Ok(new
        {
            user.Id,
            user.FullName,
            user.Email,
            user.Role,
            user.RoleTitle,
            user.Location,
            user.GitHubUsername,
            user.Summary,
            user.LangScore,
            user.ArchScore,
            user.ActScore,
            totalScore,
            activeJobsCount,
            shortlistCount,
            analysisCount,
            user.TopStack,
            user.Claims
        });
    }

    [Authorize]
    [HttpPut("{id:guid}")]
    public async Task<IActionResult> UpdateProfile(Guid id, [FromBody] UpdateProfileRequest req)
    {
        var claimId = User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (!Guid.TryParse(claimId, out var currentUserId) || currentUserId != id)
            return Forbid();

        var user = await _db.Users.FirstOrDefaultAsync(u => u.Id == id);
        if (user == null)
            return NotFound(new { message = "Kullanıcı bulunamadı." });

        if (!string.IsNullOrWhiteSpace(req.FullName))
            user.FullName = req.FullName.Trim();

        user.RoleTitle = req.RoleTitle?.Trim();
        user.Location = req.Location?.Trim();
        user.GitHubUsername = req.GitHubUsername?.Trim();
        user.Summary = req.Summary?.Trim();

        if (req.TopStack != null)
            user.TopStack = req.TopStack
                .Where(s => !string.IsNullOrWhiteSpace(s))
                .Select(s => s.Trim())
                .Distinct(StringComparer.OrdinalIgnoreCase)
                .ToList();

        await _db.SaveChangesAsync();

        return Ok(new
        {
            user.Id,
            user.FullName,
            user.Email,
            user.Role,
            user.RoleTitle,
            user.Location,
            user.GitHubUsername,
            user.Summary,
            user.LangScore,
            user.ArchScore,
            user.ActScore,
            user.TopStack
        });
    }
}

public record UpdateProfileRequest(
    string? FullName,
    string? RoleTitle,
    string? Location,
    string? GitHubUsername,
    string? Summary,
    List<string>? TopStack
);