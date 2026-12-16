using Zabbat.Application.Features.Requests.DTOs;

namespace Zabbat.Application.Features.Requests.Interfaces;

/// <summary>The admin's resolution of an amount dispute (the new path: upheld / adjusted).</summary>
public interface IAdminReconciliationService
{
    Task<RequestDetailsDto> ResolveAsync(Guid id, ResolveConflictRequest request, CancellationToken ct = default);
}
