using Zabbat.Application.Abstractions.Persistence;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Customers.DTOs;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Domain.Entities;

namespace Zabbat.Application.Features.Customers.Services;

/// <summary>
/// The addresses a customer saved to reuse. Rules: the list is always the caller's own, both parts of an address are
/// required and bounded, and deleting an id that belongs to another customer is a 404 while deleting one that is not
/// there at all is a no-op.
/// </summary>
public class CustomerAddressService : ICustomerAddressService
{
    /// <summary>Longest label accepted (the database column is 50).</summary>
    public const int MaxLabelLength = 50;

    /// <summary>Longest address text accepted (the database column is 300).</summary>
    public const int MaxTextLength = 300;

    private readonly ICustomerContext _context;
    private readonly ICustomerAddressRepository _addresses;
    private readonly IUnitOfWork _unitOfWork;

    public CustomerAddressService(ICustomerContext context, ICustomerAddressRepository addresses, IUnitOfWork unitOfWork)
    {
        _context = context;
        _addresses = addresses;
        _unitOfWork = unitOfWork;
    }

    public async Task<IReadOnlyList<CustomerAddressDto>> ListAsync(CancellationToken ct = default)
    {
        var customer = await _context.RequireCurrentAsync(ct);
        var rows = await _addresses.ListAsync(customer.Id, ct);
        return rows.Select(ToDto).ToList();
    }

    public async Task<CustomerAddressDto> AddAsync(AddCustomerAddressRequest request, CancellationToken ct = default)
    {
        var customer = await _context.RequireCurrentAsync(ct);

        var label = Require(request.Label, "اكتب اسم العنوان (زي البيت أو الشغل).", MaxLabelLength, "اسم العنوان طويل أوي (50 حرف على الأكثر).");
        var text = Require(request.Text, "اكتب العنوان بالتفصيل.", MaxTextLength, "العنوان طويل أوي (300 حرف على الأكثر).");

        var entity = new CustomerAddress
        {
            CustomerProfileId = customer.Id,
            Label = label,
            Text = text
        };

        await _addresses.AddAsync(entity, ct);
        await _unitOfWork.SaveChangesAsync(ct);

        return ToDto(entity);
    }

    public async Task DeleteAsync(Guid id, CancellationToken ct = default)
    {
        var customer = await _context.RequireCurrentAsync(ct);

        var entity = await _addresses.GetAsync(customer.Id, id, ct);

        if (entity is null)
        {
            // An id that belongs to somebody else is a 404; an id that is not there at all is a no-op
            if (await _addresses.ExistsForAnotherCustomerAsync(id, customer.Id, ct))
                throw new NotFoundAppException("العنوان مش موجود.");

            return;
        }

        _addresses.Remove(entity);
        await _unitOfWork.SaveChangesAsync(ct);
    }

    private static CustomerAddressDto ToDto(CustomerAddress entity) =>
        new(entity.Id, entity.Label, entity.Text);

    private static string Require(string? value, string missingMessage, int maxLength, string tooLongMessage)
    {
        var cleaned = (value ?? string.Empty).Trim();

        if (cleaned.Length == 0)
            throw new ValidationAppException(missingMessage);

        if (cleaned.Length > maxLength)
            throw new ValidationAppException(tooLongMessage);

        return cleaned;
    }
}
