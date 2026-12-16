using Zabbat.Application.Abstractions.Persistence;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Customers.DTOs;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Application.Features.Customers.Mappings;

namespace Zabbat.Application.Features.Customers.Services;

public class CustomerProfileService : ICustomerProfileService
{
    private readonly ICustomerContext _context;
    private readonly ICustomerRepository _customers;
    private readonly IUnitOfWork _unitOfWork;

    public CustomerProfileService(ICustomerContext context, ICustomerRepository customers, IUnitOfWork unitOfWork)
    {
        _context = context;
        _customers = customers;
        _unitOfWork = unitOfWork;
    }

    public async Task<CustomerDto> GetCurrentAsync(CancellationToken ct = default)
    {
        var customer = await _context.RequireCurrentAsync(ct);
        return await ToDtoAsync(customer, ct);
    }

    public async Task<CustomerDto> UpdateCurrentAsync(UpdateCustomerProfileRequest request, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(request.FullName) || request.FullName.Trim().Length < 3)
            throw new ValidationAppException("اكتب اسمك بالكامل.");

        var customer = await _context.RequireCurrentAsync(ct);

        customer.FullName = request.FullName.Trim();
        customer.DefaultAddress = request.DefaultAddress?.Trim();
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
