using Zabbat.Application.Features.Requests.DTOs;

namespace Zabbat.Application.Features.Requests.Interfaces;

public interface IRequestAssignmentService
{
    Task<RequestDetailsDto> AssignAsync(Guid id, AssignRequestRequest request, CancellationToken ct = default);
}
