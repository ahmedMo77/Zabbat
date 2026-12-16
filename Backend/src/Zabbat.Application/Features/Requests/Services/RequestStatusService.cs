using Zabbat.Application.Abstractions.Security;
using Zabbat.Application.Features.Requests.Interfaces;
using Zabbat.Domain.Entities;
using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Requests.Services;

public class RequestStatusService : IRequestStatusService
{
    private readonly IServiceRequestRepository _requests;
    private readonly ICurrentUser _currentUser;

    public RequestStatusService(IServiceRequestRepository requests, ICurrentUser currentUser)
    {
        _requests = requests;
        _currentUser = currentUser;
    }

    public async Task ChangeAsync(ServiceRequest request, RequestStatus to, string? note, CancellationToken ct = default)
    {
        var from = request.Status;
        request.Status = to;

        // We add the history row directly through the DbContext so EF treats it as an INSERT, not an UPDATE
        await _requests.AddHistoryAsync(new RequestStatusHistory
        {
            ServiceRequestId = request.Id,
            FromStatus = from,
            ToStatus = to,
            ChangedByUserId = _currentUser.UserId,
            Note = note,
            ChangedAt = DateTime.UtcNow
        }, ct);
    }
}
