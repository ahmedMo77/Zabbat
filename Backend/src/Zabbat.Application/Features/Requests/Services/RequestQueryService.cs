using Zabbat.Application.Common.Models;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Application.Features.Requests.DTOs;
using Zabbat.Application.Features.Requests.Interfaces;
using Zabbat.Application.Features.Requests.Models;
using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Requests.Services;

public class RequestQueryService : IRequestQueryService
{
    private readonly IServiceRequestRepository _requests;
    private readonly ICustomerContext _customerContext;
    private readonly IRequestAccessGuard _accessGuard;
    private readonly IRequestDtoFactory _dtoFactory;

    public RequestQueryService(
        IServiceRequestRepository requests,
        ICustomerContext customerContext,
        IRequestAccessGuard accessGuard,
        IRequestDtoFactory dtoFactory)
    {
        _requests = requests;
        _customerContext = customerContext;
        _accessGuard = accessGuard;
        _dtoFactory = dtoFactory;
    }

    public async Task<IReadOnlyList<RequestSummaryDto>> ListMineAsync(RequestStatus? status, CancellationToken ct = default)
    {
        var customer = await _customerContext.RequireCurrentAsync(ct);
        var list = await _requests.ListForCustomerAsync(customer.Id, status, ct);
        return list.Select(_dtoFactory.CreateSummary).ToList();
    }

    public async Task<PageDto<RequestSummaryDto>> ListMinePagedAsync(RequestStatus? status, int page, int pageSize, CancellationToken ct = default)
    {
        var customer = await _customerContext.RequireCurrentAsync(ct);

        var safePageSize = pageSize <= 0 ? 20 : Math.Min(pageSize, 200);
        var safePage = page <= 0 ? 1 : page;
        var skip = (safePage - 1) * safePageSize;

        var list = await _requests.ListForCustomerPagedAsync(customer.Id, status, skip, safePageSize, ct);
        var total = await _requests.CountForCustomerWithStatusAsync(customer.Id, status, ct);

        return PageDto<RequestSummaryDto>.Create(
            list.Select(_dtoFactory.CreateSummary).ToList(), total, safePage, safePageSize);
    }

    public async Task<RequestDetailsDto> GetDetailsAsync(Guid id, CancellationToken ct = default)
    {
        var request = await _accessGuard.RequireAccessibleAsync(id, ct);
        return await _dtoFactory.CreateDetailsAsync(request, ct);
    }

    public async Task<IReadOnlyList<RequestSummaryDto>> ListForAdminAsync(AdminRequestFilter filter, CancellationToken ct = default)
    {
        var list = await _requests.ListForAdminAsync(filter, ct);
        return list.Select(_dtoFactory.CreateSummary).ToList();
    }

    public async Task<AdminRequestPageDto> ListForAdminPagedAsync(AdminRequestFilter filter, CancellationToken ct = default)
    {
        var list = await _requests.ListForAdminAsync(filter, ct);
        var total = await _requests.CountForAdminAsync(filter, ct);

        var take = filter.Take <= 0 ? 50 : Math.Min(filter.Take, 200);
        var skip = filter.Skip < 0 ? 0 : filter.Skip;
        var pageSize = take;
        var page = pageSize == 0 ? 1 : (skip / pageSize) + 1;
        var totalPages = pageSize == 0 ? 0 : (int)Math.Ceiling(total / (double)pageSize);

        return new AdminRequestPageDto(
            list.Select(_dtoFactory.CreateSummary).ToList(),
            total,
            page,
            pageSize,
            totalPages,
            skip,
            take);
    }
}
