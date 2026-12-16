namespace Zabbat.Application.Features.Trades.DTOs;

public record TradeDto(
    Guid Id,
    string Name,
    string? IconKey,
    string? Description,
    bool IsActive,
    int SortOrder,
    int TechniciansCount);

public record TradeBriefDto(Guid Id, string Name, string? IconKey);

public record CreateTradeRequest(string Name, string? IconKey = null, string? Description = null, int SortOrder = 0);

public record UpdateTradeRequest(string Name, string? IconKey, string? Description, int SortOrder, bool IsActive);
