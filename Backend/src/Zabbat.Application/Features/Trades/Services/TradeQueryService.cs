using Zabbat.Application.Features.Trades.DTOs;
using Zabbat.Application.Features.Trades.Interfaces;
using Zabbat.Application.Features.Trades.Mappings;

namespace Zabbat.Application.Features.Trades.Services;

public class TradeQueryService : ITradeQueryService
{
    private readonly ITradeRepository _trades;

    public TradeQueryService(ITradeRepository trades) => _trades = trades;

    public async Task<IReadOnlyList<TradeDto>> ListAsync(bool onlyActive, CancellationToken ct = default)
    {
        var trades = await _trades.ListAsync(onlyActive, ct);
        return trades.Select(t => t.ToDto()).ToList();
    }
}
