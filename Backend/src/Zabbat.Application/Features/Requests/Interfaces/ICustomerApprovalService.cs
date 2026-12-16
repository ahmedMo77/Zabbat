using Zabbat.Application.Features.Requests.DTOs;

namespace Zabbat.Application.Features.Requests.Interfaces;

public interface ICustomerApprovalService
{
    Task<RequestDetailsDto> ConfirmAsync(Guid id, ConfirmAmountRequest request, CancellationToken ct = default);
    Task<RequestDetailsDto> ApproveAsync(Guid id, ApproveRequestRequest request, CancellationToken ct = default);
    Task<RequestDetailsDto> DisputeAsync(Guid id, DisputeRequestRequest request, CancellationToken ct = default);
}
