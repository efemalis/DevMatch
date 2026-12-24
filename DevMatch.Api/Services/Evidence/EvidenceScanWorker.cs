using System.Threading.Channels;
using DevMatch.Api.Data;
using DevMatch.Api.Entities;
using Microsoft.EntityFrameworkCore;

namespace DevMatch.Api.Services.Evidence;

public record EvidenceScanItem(Guid UserId, long StartedAt);

public class EvidenceScanQueue
{
    private readonly Channel<EvidenceScanItem> _channel = Channel.CreateUnbounded<EvidenceScanItem>();

    public void Enqueue(EvidenceScanItem item) => _channel.Writer.TryWrite(item);
    public IAsyncEnumerable<EvidenceScanItem> ReadAllAsync(CancellationToken ct) => _channel.Reader.ReadAllAsync(ct);
}

/// <summary>
/// Web'den başlatılan taramaları yürütür. Kullanıcı taramayı iptal eder veya
/// yenisini başlatırsa kaydı değişir; eski tarama bir sonraki adımda durur.
/// </summary>
public class EvidenceScanWorker(
    EvidenceScanQueue queue,
    GitHubScanner scanner,
    IServiceScopeFactory scopes,
    ILogger<EvidenceScanWorker> logger) : BackgroundService
{
    private const int Parallel = 3;

    private class ScanCancelledException : Exception;

    protected override async Task ExecuteAsync(CancellationToken ct)
    {
        // Sunucu kapanırken yarım kalan taramalar baştan başlar.
        using (var scope = scopes.CreateScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
            foreach (var s in await db.WebScans.Where(s => s.Error == null).Select(s => new { s.UserId, s.StartedAt }).ToListAsync(ct))
                queue.Enqueue(new EvidenceScanItem(s.UserId, s.StartedAt));
        }
        await Task.WhenAll(Enumerable.Range(0, Parallel).Select(_ => Loop(ct)));
    }

    private async Task Loop(CancellationToken ct)
    {
        await foreach (var item in queue.ReadAllAsync(ct))
        {
            try
            {
                await Run(item, ct);
            }
            catch (ScanCancelledException)
            {
                // Kullanıcı vazgeçti; yazılacak bir şey yok.
            }
            catch (Exception e) when (!ct.IsCancellationRequested)
            {
                logger.LogError(e, "Tarama kaydedilemedi: {UserId}", item.UserId);
            }
        }
    }

    private async Task Run(EvidenceScanItem item, CancellationToken ct)
    {
        using var scope = scopes.CreateScope();
        var db = scope.ServiceProvider.GetRequiredService<AppDbContext>();
        var mine = db.WebScans.Where(s => s.UserId == item.UserId && s.StartedAt == item.StartedAt);
        var scan = await mine.AsNoTracking().FirstOrDefaultAsync(ct);
        if (scan is not { Error: null }) return;

        List<string> log = [];
        async Task Step(string stage, int percent, params string[] lines)
        {
            log = log.Concat(lines).Distinct().TakeLast(150).ToList();
            var json = WebJson.Write(log);
            var changed = await mine.ExecuteUpdateAsync(u => u
                .SetProperty(s => s.Stage, stage).SetProperty(s => s.Percent, percent).SetProperty(s => s.LogJson, json), ct);
            if (changed == 0) throw new ScanCancelledException();
        }

        try
        {
            var snapshot = await scanner.Fetch(scan.GitHub, Step, ct);
            await Step("scoring", 92);
            var report = ProfileBuilder.Build(snapshot, WebJson.Read<List<CvClaim>>(scan.ClaimsJson), DateTimeOffset.UtcNow.ToUnixTimeMilliseconds());
            await Finish(db, scan, report, WebJson.Write(log), ct);
        }
        catch (Exception e) when (e is not ScanCancelledException && !ct.IsCancellationRequested)
        {
            if (e is not ScanException) logger.LogError(e, "Tarama hatası: {GitHub}", scan.GitHub);
            var code = (e as ScanException)?.Code ?? "network";
            var reset = (e as ScanException)?.ResetAt;
            await mine.ExecuteUpdateAsync(u => u.SetProperty(s => s.Error, code).SetProperty(s => s.ResetAt, reset), ct);
        }
    }

    private static async Task Finish(AppDbContext db, WebScan scan, EvidenceReport report, string logJson, CancellationToken ct)
    {
        await using var tx = await db.Database.BeginTransactionAsync(ct);
        if (await db.WebScans.Where(s => s.UserId == scan.UserId && s.StartedAt == scan.StartedAt).ExecuteDeleteAsync(ct) == 0)
            throw new ScanCancelledException();

        var saved = await db.WebEvidence.FindAsync([scan.UserId], ct);
        if (saved == null) db.WebEvidence.Add(saved = new WebEvidence { UserId = scan.UserId });
        // Başka bir hesap taranırsa eski yayın izni ona geçmez.
        saved.IsPublic = saved.IsPublic && string.Equals(saved.GitHub, report.Github, StringComparison.OrdinalIgnoreCase);
        saved.GitHub = report.Github;
        saved.CvName = scan.CvName;
        saved.ReportJson = WebJson.Write(report);
        saved.LogJson = logJson;
        saved.StartedAt = scan.StartedAt;
        db.WebNotices.Add(new WebNotice { UserId = scan.UserId, Kind = "scanDone", At = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds() });
        await db.SaveChangesAsync(ct);
        await tx.CommitAsync(ct);
    }
}
