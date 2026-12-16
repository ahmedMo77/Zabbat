namespace Zabbat.Application.Features.Customers.Interfaces;

/// <summary>
/// The technicians the customer saved. The list is the caller's own only, saving twice is a no-op and deleting
/// something that is not there is a no-op too.
/// </summary>
public interface ICustomerSavedTechnicianService
{
    Task<IReadOnlyList<Guid>> ListAsync(CancellationToken ct = default);
    Task SaveAsync(string technicianId, CancellationToken ct = default);
    Task DeleteAsync(string technicianId, CancellationToken ct = default);
}
