using Zabbat.Domain.Entities;
using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Requests.Interfaces;

/// <summary>A single place to change a request's status and record it in the history.</summary>
public interface IRequestStatusService
{
    Task ChangeAsync(ServiceRequest request, RequestStatus to, string? note, CancellationToken ct = default);
}
