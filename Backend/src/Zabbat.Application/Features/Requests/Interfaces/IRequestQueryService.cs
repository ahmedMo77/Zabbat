using Zabbat.Application.Common.Models;
using Zabbat.Application.Features.Requests.DTOs;
using Zabbat.Application.Features.Requests.Models;
using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Requests.Interfaces;

public interface IRequestQueryService
{
    Task<IReadOnlyList<RequestSummaryDto>> ListMineAsync(RequestStatus? status, CancellationToken ct = default);
    Task<PageDto<RequestSummaryDto>> ListMinePagedAsync(RequestStatus? status, int page, int pageSize, CancellationToken ct = default);
    Task<RequestDetailsDto> GetDetailsAsync(Guid id, CancellationToken ct = default);
    Task<IReadOnlyList<RequestSummaryDto>> ListForAdminAsync(AdminRequestFilter filter, CancellationToken ct = default);
    Task<AdminRequestPageDto> ListForAdminPagedAsync(AdminRequestFilter filter, CancellationToken ct = default);
}
