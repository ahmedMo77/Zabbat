using Zabbat.Domain.Entities;

namespace Zabbat.Application.Features.Customers.Interfaces;

/// <summary>Storage for the customer's saved addresses. Every query is scoped to one customer.</summary>
public interface ICustomerAddressRepository
{
    Task<List<CustomerAddress>> ListAsync(Guid customerProfileId, CancellationToken ct = default);
    Task<CustomerAddress?> GetAsync(Guid customerProfileId, Guid id, CancellationToken ct = default);
    Task<bool> ExistsForAnotherCustomerAsync(Guid id, Guid customerProfileId, CancellationToken ct = default);
    Task AddAsync(CustomerAddress entity, CancellationToken ct = default);
    void Remove(CustomerAddress entity);
}
