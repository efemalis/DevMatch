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
public class InvitesController : ControllerBase
{
    private readonly AppDbContext _db;

    public InvitesController(AppDbContext db)
    {
        _db = db;
    }

    public record CreateInviteRequest(
        Guid CompanyId,
        Guid DeveloperId,
        string CompanyName,
        string CandidateName,
        string RoleTitle,
        List<string> AvailableSlots
    );

    public record SelectSlotRequest(string SelectedSlot);

    [HttpGet]
    public async Task<IActionResult> GetInvites()
    {
        var claimId = User.FindFirstValue(ClaimTypes.NameIdentifier);
        var role = User.FindFirstValue(ClaimTypes.Role);

        if (!Guid.TryParse(claimId, out var userId))
            return Unauthorized();

        var query = _db.InterviewInvites.AsQueryable();

        if (string.Equals(role, "Company", StringComparison.OrdinalIgnoreCase))
            query = query.Where(i => i.CompanyId == userId);
        else
            query = query.Where(i => i.DeveloperId == userId);

        var invites = await query
            .OrderByDescending(i => i.CreatedAt)
            .ToListAsync();

        return Ok(invites);
    }

    [HttpPost]
    public async Task<IActionResult> CreateInvite([FromBody] CreateInviteRequest req)
    {
        var claimId = User.FindFirstValue(ClaimTypes.NameIdentifier);
        var role = User.FindFirstValue(ClaimTypes.Role);

        if (!Guid.TryParse(claimId, out var companyId))
            return Unauthorized();

        if (!string.Equals(role, "Company", StringComparison.OrdinalIgnoreCase))
            return Forbid();

        if (req.DeveloperId == Guid.Empty)
            return BadRequest(new { message = "Geçerli bir geliştirici seçilmelidir." });

        var slots = req.AvailableSlots?
            .Where(s => !string.IsNullOrWhiteSpace(s))
            .Select(s => s.Trim())
            .Distinct()
            .ToList() ?? new List<string>();

        if (slots.Count == 0)
            return BadRequest(new { message = "En az bir mülakat zaman dilimi girilmelidir." });

        var invite = new InterviewInvite
        {
            CompanyId = companyId,
            DeveloperId = req.DeveloperId,
            CompanyName = req.CompanyName.Trim(),
            CandidateName = req.CandidateName.Trim(),
            RoleTitle = req.RoleTitle.Trim(),
            AvailableSlots = slots
        };

        _db.InterviewInvites.Add(invite);
        await _db.SaveChangesAsync();

        return Ok(invite);
    }

    [HttpPatch("{id:guid}/select-slot")]
    public async Task<IActionResult> SelectSlot(Guid id, [FromBody] SelectSlotRequest req)
    {
        var claimId = User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (!Guid.TryParse(claimId, out var userId))
            return Unauthorized();

        var invite = await _db.InterviewInvites.FindAsync(id);
        if (invite == null)
            return NotFound(new { message = "Davet bulunamadı." });

        if (invite.DeveloperId != userId)
            return Forbid();

        var slot = req.SelectedSlot?.Trim();
        if (string.IsNullOrWhiteSpace(slot) || !invite.AvailableSlots.Contains(slot))
            return BadRequest(new { message = "Seçilen zaman dilimi bu davet için geçerli değil." });

        invite.SelectedSlot = slot;
        await _db.SaveChangesAsync();

        return Ok(invite);
    }
}