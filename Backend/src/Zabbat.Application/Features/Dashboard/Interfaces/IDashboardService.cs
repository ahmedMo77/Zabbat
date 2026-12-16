using Zabbat.Application.Features.Dashboard.DTOs;

namespace Zabbat.Application.Features.Dashboard.Interfaces;

public interface IDashboardService
{
    Task<DashboardSummaryDto> GetSummaryAsync(DateTime? from, DateTime? to, CancellationToken ct = default);
}
