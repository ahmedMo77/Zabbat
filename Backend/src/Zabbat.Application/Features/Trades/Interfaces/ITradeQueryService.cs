using Zabbat.Application.Features.Trades.DTOs;

namespace Zabbat.Application.Features.Trades.Interfaces;

public interface ITradeQueryService
{
    Task<IReadOnlyList<TradeDto>> ListAsync(bool onlyActive, CancellationToken ct = default);
}
