using Zabbat.Application.Common.Models;
using Zabbat.Application.Features.Technicians.DTOs;

namespace Zabbat.Application.Features.Technicians.Interfaces;

public interface ITechnicianQueryService
{
    Task<IReadOnlyList<TechnicianDto>> ListAsync(string? search, Guid? tradeId, bool? isSuspended, CancellationToken ct = default);
    Task<PageDto<TechnicianDto>> ListPagedAsync(string? search, Guid? tradeId, bool? isSuspended, int page, int pageSize, CancellationToken ct = default);
    Task<TechnicianDto> GetAsync(Guid id, CancellationToken ct = default);
    Task<TechnicianDto> GetCurrentAsync(CancellationToken ct = default);
}
