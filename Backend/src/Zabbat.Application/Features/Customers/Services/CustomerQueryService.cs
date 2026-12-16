using Zabbat.Application.Common.Models;
using Zabbat.Application.Features.Customers.DTOs;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Application.Features.Customers.Mappings;

namespace Zabbat.Application.Features.Customers.Services;

public class CustomerQueryService : ICustomerQueryService
{
    private readonly ICustomerRepository _customers;

    public CustomerQueryService(ICustomerRepository customers) => _customers = customers;

    public async Task<IReadOnlyList<CustomerDto>> ListAsync(string? search, bool? isBlocked, CancellationToken ct = default)
    {
        var customers = await _customers.ListAsync(search, isBlocked, ct);
        var counts = await _customers.GetRequestCountsAsync(customers.Select(c => c.Id).ToList(), ct);

        return customers
            .Select(c => c.ToDto(counts.TryGetValue(c.Id, out var count) ? count : 0))
            .ToList();
    }

    public async Task<PageDto<CustomerDto>> ListPagedAsync(string? search, bool? isBlocked, int page, int pageSize, CancellationToken ct = default)
    {
        var safePageSize = pageSize <= 0 ? 20 : Math.Min(pageSize, 200);
        var safePage = page <= 0 ? 1 : page;
        var skip = (safePage - 1) * safePageSize;

        var customers = await _customers.ListPagedAsync(search, isBlocked, skip, safePageSize, ct);
        var total = await _customers.CountFilteredAsync(search, isBlocked, ct);
        var counts = await _customers.GetRequestCountsAsync(customers.Select(c => c.Id).ToList(), ct);

        var items = customers
            .Select(c => c.ToDto(counts.TryGetValue(c.Id, out var count) ? count : 0))
            .ToList();

        return PageDto<CustomerDto>.Create(items, total, safePage, safePageSize);
    }
}
