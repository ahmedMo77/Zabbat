using Zabbat.Application.Abstractions.Persistence;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Customers.DTOs;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Application.Features.Customers.Mappings;
using Zabbat.Application.Support;
using Zabbat.Domain.Entities;

namespace Zabbat.Application.Features.Customers.Services;

/// <summary>
/// The customer's contact numbers. Rules: only one default, the first number becomes the default automatically,
/// and deleting the default promotes the oldest remaining number (or there is no default when no numbers are left).
/// </summary>
public class CustomerPhoneService : ICustomerPhoneService
{
    private readonly ICustomerContext _context;
    private readonly ICustomerPhoneRepository _phones;
    private readonly IUnitOfWork _unitOfWork;

    public CustomerPhoneService(ICustomerContext context, ICustomerPhoneRepository phones, IUnitOfWork unitOfWork)
    {
        _context = context;
        _phones = phones;
        _unitOfWork = unitOfWork;
    }

    public async Task<IReadOnlyList<CustomerPhoneDto>> ListAsync(CancellationToken ct = default)
    {
        var customer = await _context.RequireCurrentAsync(ct);
        return await ListForAsync(customer.Id, ct);
    }

    public async Task<IReadOnlyList<CustomerPhoneDto>> AddAsync(AddCustomerPhoneRequest request, CancellationToken ct = default)
    {
        var customer = await _context.RequireCurrentAsync(ct);
        var phone = Normalize(request.Phone);

        if (await _phones.FindByNumberAsync(customer.Id, phone, ct) is not null)
            throw new ValidationAppException("الرقم ده محفوظ عندك بالفعل.");

        var existing = await _phones.ListAsync(customer.Id, ct);

        // The first number becomes the default automatically
        var makeDefault = request.IsDefault || existing.Count == 0;

        if (makeDefault)
            await ClearDefaultAsync(customer.Id, ct);

        await _phones.AddAsync(new CustomerPhone
        {
            CustomerProfileId = customer.Id,
            Phone = phone,
            Label = CleanLabel(request.Label),
            IsDefault = makeDefault
        }, ct);

        await _unitOfWork.SaveChangesAsync(ct);
        return await ListForAsync(customer.Id, ct);
    }

    public async Task<IReadOnlyList<CustomerPhoneDto>> UpdateAsync(Guid id, UpdateCustomerPhoneRequest request, CancellationToken ct = default)
    {
        var customer = await _context.RequireCurrentAsync(ct);
        var phone = Normalize(request.Phone);

        var entity = await _phones.GetByIdAsync(customer.Id, id, ct)
                     ?? throw new NotFoundAppException("الرقم ده مش من أرقامك.");

        var duplicate = await _phones.FindByNumberAsync(customer.Id, phone, ct);
        if (duplicate is not null && duplicate.Id != entity.Id)
            throw new ValidationAppException("الرقم ده محفوظ عندك بالفعل.");

        var all = await _phones.ListAsync(customer.Id, ct);

        if (request.IsDefault)
        {
            await ClearDefaultAsync(customer.Id, ct);
            entity.IsDefault = true;
        }
        else if (entity.IsDefault)
        {
            // You cannot leave no default while other numbers exist - you have to pick one instead
            if (all.Any(p => p.Id != entity.Id))
                throw new ValidationAppException("اختار رقم تاني يكون الافتراضي الأول.");

            entity.IsDefault = true; // The only number stays the default
        }

        entity.Phone = phone;
        entity.Label = CleanLabel(request.Label);
        _phones.Update(entity);

        await _unitOfWork.SaveChangesAsync(ct);
        return await ListForAsync(customer.Id, ct);
    }

    public async Task<IReadOnlyList<CustomerPhoneDto>> DeleteAsync(Guid id, CancellationToken ct = default)
    {
        var customer = await _context.RequireCurrentAsync(ct);

        var entity = await _phones.GetByIdAsync(customer.Id, id, ct)
                     ?? throw new NotFoundAppException("الرقم ده مش من أرقامك.");

        var wasDefault = entity.IsDefault;
        _phones.Remove(entity);
        await _unitOfWork.SaveChangesAsync(ct);

        if (wasDefault)
        {
            var remaining = await _phones.ListAsync(customer.Id, ct);
            var next = remaining.OrderBy(p => p.CreatedAt).FirstOrDefault();
            if (next is not null)
            {
                next.IsDefault = true;
                _phones.Update(next);
                await _unitOfWork.SaveChangesAsync(ct);
            }
        }

        return await ListForAsync(customer.Id, ct);
    }

    private async Task<IReadOnlyList<CustomerPhoneDto>> ListForAsync(Guid customerProfileId, CancellationToken ct)
    {
        var phones = await _phones.ListAsync(customerProfileId, ct);
        return phones
            .OrderByDescending(p => p.IsDefault)
            .ThenBy(p => p.CreatedAt)
            .Select(p => p.ToDto())
            .ToList();
    }

    private async Task ClearDefaultAsync(Guid customerProfileId, CancellationToken ct)
    {
        var phones = await _phones.ListAsync(customerProfileId, ct);
        foreach (var phone in phones.Where(p => p.IsDefault))
        {
            phone.IsDefault = false;
            _phones.Update(phone);
        }
    }

    private static string Normalize(string? value)
    {
        var phone = PhoneNumber.Normalize(value);
        if (!PhoneNumber.IsValid(phone))
            throw new ValidationAppException("رقم الموبايل مش صحيح.");

        return phone;
    }

    private static string? CleanLabel(string? label) =>
        string.IsNullOrWhiteSpace(label) ? null : label.Trim();
}
