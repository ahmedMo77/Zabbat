using Zabbat.Domain.Entities;

namespace Zabbat.Application.Features.Requests.Interfaces;

/// <summary>All the permission checks on requests in one place.</summary>
public interface IRequestAccessGuard
{
    Task<ServiceRequest> RequireAccessibleAsync(Guid id, CancellationToken ct = default);
    Task<ServiceRequest> RequireAssignedJobAsync(Guid id, CancellationToken ct = default);
}
