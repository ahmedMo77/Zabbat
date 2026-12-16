using Zabbat.Domain.Entities;
using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Settings.Interfaces;

/// <summary>The effective visit fee for a given request (fixed or per trade) at snapshot time.</summary>
public record VisitFeeSnapshot(decimal Amount, VisitFeeMode Mode, string? Note);

public interface IVisitFeeService
{
    Task<VisitFeeSnapshot> ResolveAsync(Guid tradeId, CancellationToken ct = default);

    // There is deliberately no "apply to an existing request" method: the fee is snapshotted once, at creation.
}
