using Zabbat.Application.Common.Models;
using Zabbat.Application.Features.Requests.DTOs;
using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Requests.Interfaces;

public interface ITechnicianJobService
{
    Task<IReadOnlyList<RequestSummaryDto>> ListMyJobsAsync(RequestStatus? status, CancellationToken ct = default);
    Task<PageDto<RequestSummaryDto>> ListMyJobsPagedAsync(RequestStatus? status, int page, int pageSize, CancellationToken ct = default);
    Task<RequestDetailsDto> MarkOnTheWayAsync(Guid id, CancellationToken ct = default);
    Task<RequestDetailsDto> MarkArrivedAsync(Guid id, CancellationToken ct = default);
    Task<RequestDetailsDto> StartWorkAsync(Guid id, CancellationToken ct = default);
    Task<RequestDetailsDto> CompleteAsync(Guid id, CompleteJobRequest request, CancellationToken ct = default);
    Task<RequestDetailsDto> RefuseAsync(Guid id, RefuseJobRequest request, CancellationToken ct = default);
}
