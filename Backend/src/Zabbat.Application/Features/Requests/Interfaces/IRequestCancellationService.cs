using Zabbat.Application.Features.Requests.DTOs;

namespace Zabbat.Application.Features.Requests.Interfaces;

public interface IRequestCancellationService
{
    Task<RequestDetailsDto> CancelAsync(Guid id, CancelRequestRequest request, CancellationToken ct = default);
}
