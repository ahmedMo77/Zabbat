using Zabbat.Application.Features.Technicians.Models;
using Zabbat.Domain.Entities;

namespace Zabbat.Application.Features.Technicians.Interfaces;

public interface ITechnicianRepository
{
    Task<TechnicianProfile?> GetByIdAsync(Guid id, CancellationToken ct = default);
    Task<TechnicianProfile?> GetByUserIdAsync(Guid userId, CancellationToken ct = default);
    Task<List<TechnicianProfile>> ListAsync(string? search, Guid? tradeId, bool? isSuspended, CancellationToken ct = default);
    Task<List<TechnicianProfile>> ListPagedAsync(string? search, Guid? tradeId, bool? isSuspended, int skip, int take, CancellationToken ct = default);
    Task<int> CountFilteredAsync(string? search, Guid? tradeId, bool? isSuspended, CancellationToken ct = default);
    Task<TechnicianStats> GetStatsAsync(Guid technicianId, CancellationToken ct = default);
    Task AddAsync(TechnicianProfile profile, CancellationToken ct = default);
    void Update(TechnicianProfile profile);
}
