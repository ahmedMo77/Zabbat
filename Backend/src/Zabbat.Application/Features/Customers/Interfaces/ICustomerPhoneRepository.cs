using Zabbat.Domain.Entities;

namespace Zabbat.Application.Features.Customers.Interfaces;

public interface ICustomerPhoneRepository
{
    Task<List<CustomerPhone>> ListAsync(Guid customerProfileId, CancellationToken ct = default);
    Task<CustomerPhone?> GetByIdAsync(Guid customerProfileId, Guid id, CancellationToken ct = default);
    Task<CustomerPhone?> FindByNumberAsync(Guid customerProfileId, string phone, CancellationToken ct = default);
    Task<string?> GetDefaultNumberAsync(Guid customerProfileId, CancellationToken ct = default);
    Task<int> CountAsync(Guid customerProfileId, CancellationToken ct = default);
    Task AddAsync(CustomerPhone phone, CancellationToken ct = default);
    void Update(CustomerPhone phone);
    void Remove(CustomerPhone phone);
}
