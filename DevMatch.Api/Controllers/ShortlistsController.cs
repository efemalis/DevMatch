using System.Security.Claims;
using DevMatch.Api.Data;
using DevMatch.Api.Entities;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace DevMatch.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
[Authorize]
public class ShortlistsController : ControllerBase
{
    private readonly AppDbContext _db;

    public ShortlistsController(AppDbContext db)
    {
        _db = db;
    }

    public record ToggleShortlistRequest(
        Guid? UserId,
        string TargetId,
        string TargetName,
        string TargetRole,
        bool IsCompanyAction
    );

    [HttpGet]
    public async Task<IActionResult> GetShortlists()
    {
        var claimId = User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (!Guid.TryParse(claimId, out var userId))
            return Unauthorized();

        var items = await _db.ShortlistEntries
            .Where(s => s.UserId == userId)
            .OrderByDescending(s => s.CreatedAt)
            .ToListAsync();

        return Ok(items);
    }

    [HttpPost("toggle")]
    public async Task<IActionResult> Toggle([FromBody] ToggleShortlistRequest req)
    {
        var claimId = User.FindFirstValue(ClaimTypes.NameIdentifier);
        var role = User.FindFirstValue(ClaimTypes.Role);
        if (!Guid.TryParse(claimId, out var userId))
            return Unauthorized();

        if (string.IsNullOrWhiteSpace(req.TargetId))
            return BadRequest(new { message = "TargetId zorunludur." });

        var existing = await _db.ShortlistEntries
            .FirstOrDefaultAsync(s => s.UserId == userId && s.TargetId == req.TargetId);

        if (existing != null)
        {
            _db.ShortlistEntries.Remove(existing);
            await _db.SaveChangesAsync();
            return Ok(new { shortlisted = false });
        }

        var entry = new ShortlistEntry
        {
            UserId = userId,
            TargetId = req.TargetId.Trim(),
            TargetName = req.TargetName?.Trim() ?? string.Empty,
            TargetRole = req.TargetRole?.Trim() ?? string.Empty,
            IsCompanyAction = string.Equals(role, "Company", StringComparison.OrdinalIgnoreCase)
        };

        _db.ShortlistEntries.Add(entry);
        await _db.SaveChangesAsync();

        return Ok(new { shortlisted = true });
    }
}