using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Requests.Models;

public record AdminRequestFilter(
    RequestStatus? Status,
    Guid? TradeId,
    Guid? TechnicianId,
    DateTime? From,
    DateTime? To,
    string? Search,
    int Skip = 0,
    int Take = 50,
    IReadOnlyList<RequestStatus>? Statuses = null);
