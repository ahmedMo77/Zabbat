using Zabbat.Application.Features.Technicians.DTOs;

namespace Zabbat.Application.Features.Technicians.Interfaces;

public interface ITechnicianSummaryService
{
    Task<TechnicianSummaryDto> GetMySummaryAsync(CancellationToken ct = default);
}
