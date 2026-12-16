using Zabbat.Application.Features.Requests.DTOs;
using Zabbat.Domain.Entities;

namespace Zabbat.Application.Features.Requests.Interfaces;

public interface IRequestDtoFactory
{
    RequestSummaryDto CreateSummary(ServiceRequest request);
    Task<RequestDetailsDto> CreateDetailsAsync(ServiceRequest request, CancellationToken ct = default);
}
