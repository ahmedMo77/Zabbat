using Zabbat.Application.Features.Trades.DTOs;
using Zabbat.Domain.Entities;

namespace Zabbat.Application.Features.Trades.Mappings;

public static class TradeMappings
{
    public static TradeBriefDto ToBriefDto(this Trade trade) => new(trade.Id, trade.Name, trade.IconKey);

    public static TradeDto ToDto(this Trade trade) => new(
        trade.Id,
        trade.Name,
        trade.IconKey,
        trade.Description,
        trade.IsActive,
        trade.SortOrder,
        trade.Technicians.Count);
}
