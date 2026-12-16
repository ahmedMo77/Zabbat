using Zabbat.Application.Features.Requests.DTOs;

namespace Zabbat.Application.Features.Requests.Interfaces;

public interface IDisputeResolutionService
{
    Task<RequestDetailsDto> ResolveAsync(Guid id, ResolveDisputeRequest request, CancellationToken ct = default);
}
