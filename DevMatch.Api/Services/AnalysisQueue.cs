using System.Threading.Channels;

namespace DevMatch.Api.Services;

public record AnalysisWorkItem(Guid JobId, Guid UserId, string GitHubUsername, string CvText);

public class AnalysisQueue
{
    private readonly Channel<AnalysisWorkItem> _channel = Channel.CreateUnbounded<AnalysisWorkItem>();

    public ValueTask EnqueueAsync(AnalysisWorkItem item, CancellationToken ct = default)
        => _channel.Writer.WriteAsync(item, ct);

    public IAsyncEnumerable<AnalysisWorkItem> ReadAllAsync(CancellationToken ct)
        => _channel.Reader.ReadAllAsync(ct);
}