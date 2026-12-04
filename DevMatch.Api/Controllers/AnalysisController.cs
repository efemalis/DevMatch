using System.Security.Claims;
using System.Text.Json;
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
public class AnalysisController : ControllerBase
{
    private readonly AppDbContext _db;
    private readonly AnalysisQueue _queue;

    public AnalysisController(AppDbContext db, AnalysisQueue queue)
    {
        _db = db;
        _queue = queue;
    }

    public record RunAnalysisRequest(Guid? UserId, string GitHubUsername, string CvText);

    [HttpPost("run")]
    public async Task<IActionResult> RunAnalysis([FromBody] RunAnalysisRequest req)
    {
        var claimId = User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (!Guid.TryParse(claimId, out var currentUserId))
            return Unauthorized();

        var username = req.GitHubUsername?.Trim().TrimStart('@');
        if (string.IsNullOrWhiteSpace(username))
            return BadRequest(new { message = "GitHub kullanıcı adı zorunludur." });

        var job = new AnalysisJob
        {
            UserId = currentUserId,
            GitHubUsername = username,
            CvText = req.CvText?.Trim() ?? string.Empty,
            Status = JobStatus.Queued
        };

        _db.AnalysisJobs.Add(job);
        await _db.SaveChangesAsync();

        await _queue.EnqueueAsync(new AnalysisWorkItem(job.Id, currentUserId, username, job.CvText));

        return Accepted(new
        {
            jobId = job.Id,
            status = job.Status.ToString(),
            message = "Analiz kuyruğa alındı."
        });
    }

    [HttpGet("{jobId:guid}")]
    public async Task<IActionResult> GetJobStatus(Guid jobId)
    {
        var claimId = User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (!Guid.TryParse(claimId, out var currentUserId))
            return Unauthorized();

        var job = await _db.AnalysisJobs.FirstOrDefaultAsync(j => j.Id == jobId && j.UserId == currentUserId);
        if (job == null)
            return NotFound(new { message = "Analiz kaydı bulunamadı." });

        object? parsedResult = null;
        if (!string.IsNullOrWhiteSpace(job.ResultJson))
        {
            parsedResult = JsonSerializer.Deserialize<object>(job.ResultJson);
        }

        return Ok(new
        {
            jobId = job.Id,
            gitHubUsername = job.GitHubUsername,
            status = job.Status.ToString(),
            errorMessage = job.ErrorMessage,
            createdAt = job.CreatedAt,
            completedAt = job.CompletedAt,
            result = parsedResult
        });
    }

    [HttpGet("history")]
    public async Task<IActionResult> GetHistory()
    {
        var claimId = User.FindFirstValue(ClaimTypes.NameIdentifier);
        if (!Guid.TryParse(claimId, out var currentUserId))
            return Unauthorized();

        var history = await _db.AnalysisJobs
            .Where(a => a.UserId == currentUserId)
            .OrderByDescending(a => a.CreatedAt)
            .Take(15)
            .Select(a => new
            {
                a.Id,
                a.GitHubUsername,
                status = a.Status.ToString(),
                a.ErrorMessage,
                a.CreatedAt,
                a.CompletedAt
            })
            .ToListAsync();

        return Ok(history);
    }
}