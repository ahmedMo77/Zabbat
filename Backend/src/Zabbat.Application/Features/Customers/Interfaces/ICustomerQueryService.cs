using Zabbat.Application.Common.Models;
using Zabbat.Application.Features.Customers.DTOs;

namespace Zabbat.Application.Features.Customers.Interfaces;

public interface ICustomerQueryService
{
    Task<IReadOnlyList<CustomerDto>> ListAsync(string? search, bool? isBlocked, CancellationToken ct = default);
    Task<PageDto<CustomerDto>> ListPagedAsync(string? search, bool? isBlocked, int page, int pageSize, CancellationToken ct = default);
}
