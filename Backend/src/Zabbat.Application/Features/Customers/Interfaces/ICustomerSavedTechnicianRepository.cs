using Zabbat.Domain.Entities;

namespace Zabbat.Application.Features.Customers.Interfaces;

/// <summary>Storage for the customer's saved technicians. Every query is scoped to one customer.</summary>
public interface ICustomerSavedTechnicianRepository
{
    Task<List<Guid>> ListTechnicianIdsAsync(Guid customerProfileId, CancellationToken ct = default);
    Task<bool> ExistsAsync(Guid customerProfileId, Guid technicianProfileId, CancellationToken ct = default);
    Task AddAsync(CustomerSavedTechnician entity, CancellationToken ct = default);
    Task<bool> RemoveAsync(Guid customerProfileId, Guid technicianProfileId, CancellationToken ct = default);
}
