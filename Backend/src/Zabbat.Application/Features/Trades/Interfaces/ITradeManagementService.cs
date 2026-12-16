using Zabbat.Application.Features.Trades.DTOs;

namespace Zabbat.Application.Features.Trades.Interfaces;

public interface ITradeManagementService
{
    Task<TradeDto> CreateAsync(CreateTradeRequest request, CancellationToken ct = default);
    Task<TradeDto> UpdateAsync(Guid id, UpdateTradeRequest request, CancellationToken ct = default);
}
