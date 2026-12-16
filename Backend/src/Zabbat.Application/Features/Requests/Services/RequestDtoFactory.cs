using Zabbat.Application.Features.Requests.DTOs;
using Zabbat.Application.Features.Requests.Interfaces;
using Zabbat.Application.Features.Requests.Mappings;
using Zabbat.Domain.Entities;

namespace Zabbat.Application.Features.Requests.Services;

public class RequestDtoFactory : IRequestDtoFactory
{
    private readonly IServiceRequestRepository _requests;

    public RequestDtoFactory(IServiceRequestRepository requests) => _requests = requests;

    public RequestSummaryDto CreateSummary(ServiceRequest request) => request.ToSummaryDto();

    public async Task<RequestDetailsDto> CreateDetailsAsync(ServiceRequest request, CancellationToken ct = default)
    {
        var customerRequestsCount = await _requests.CountForCustomerAsync(request.CustomerProfileId, ct);
        return request.ToDetailsDto(customerRequestsCount);
    }
}
