using Zabbat.Application.Features.Requests.DTOs;

namespace Zabbat.Application.Features.Requests.Interfaces;

public interface IRequestCreationService
{
    Task<RequestDetailsDto> CreateAsync(CreateRequestRequest request, CancellationToken ct = default);
}
