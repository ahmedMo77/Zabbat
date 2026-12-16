using Zabbat.Application.Abstractions.Persistence;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Customers.DTOs;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Application.Features.Customers.Mappings;

namespace Zabbat.Application.Features.Customers.Services;

public class CustomerManagementService : ICustomerManagementService
{
    private readonly ICustomerRepository _customers;
    private readonly IUnitOfWork _unitOfWork;

    public CustomerManagementService(ICustomerRepository customers, IUnitOfWork unitOfWork)
    {
        _customers = customers;
        _unitOfWork = unitOfWork;
    }

    public async Task<CustomerDto> BlockAsync(Guid id, BlockCustomerRequest request, CancellationToken ct = default)
    {
        var customer = await _customers.GetByIdAsync(id, ct) ?? throw new NotFoundAppException("العميل مش موجود.");

        customer.IsBlocked = true;
        customer.BlockReason = request.Reason?.Trim();
        _customers.Update(customer);
        await _unitOfWork.SaveChangesAsync(ct);

        return await ToDtoAsync(customer, ct);
    }

    public async Task<CustomerDto> UnblockAsync(Guid id, CancellationToken ct = default)
    {
        var customer = await _customers.GetByIdAsync(id, ct) ?? throw new NotFoundAppException("العميل مش موجود.");

        customer.IsBlocked = false;
        customer.BlockReason = null;
        _customers.Update(customer);
        await _unitOfWork.SaveChangesAsync(ct);

        return await ToDtoAsync(customer, ct);
    }

    private async Task<CustomerDto> ToDtoAsync(Zabbat.Domain.Entities.CustomerProfile customer, CancellationToken ct)
    {
        var counts = await _customers.GetRequestCountsAsync(new List<Guid> { customer.Id }, ct);
        return customer.ToDto(counts.TryGetValue(customer.Id, out var count) ? count : 0);
    }
}
