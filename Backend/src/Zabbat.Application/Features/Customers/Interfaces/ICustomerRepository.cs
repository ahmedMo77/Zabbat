using Zabbat.Domain.Entities;

namespace Zabbat.Application.Features.Customers.Interfaces;

public interface ICustomerRepository
{
    Task<CustomerProfile?> GetByIdAsync(Guid id, CancellationToken ct = default);
    Task<CustomerProfile?> GetByUserIdAsync(Guid userId, CancellationToken ct = default);
    Task<List<CustomerProfile>> ListAsync(string? search, bool? isBlocked, CancellationToken ct = default);
    Task<List<CustomerProfile>> ListPagedAsync(string? search, bool? isBlocked, int skip, int take, CancellationToken ct = default);
    Task<int> CountFilteredAsync(string? search, bool? isBlocked, CancellationToken ct = default);
    Task<int> CountAsync(DateTime? from, CancellationToken ct = default);
    Task<Dictionary<Guid, int>> GetRequestCountsAsync(IReadOnlyCollection<Guid> customerIds, CancellationToken ct = default);
    Task AddAsync(CustomerProfile profile, CancellationToken ct = default);
    void Update(CustomerProfile profile);
}
