using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Auth.DTOs;
using Zabbat.Application.Features.Auth.Interfaces;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Application.Features.Technicians.Interfaces;
using Zabbat.Domain.Constants;

namespace Zabbat.Application.Features.Auth.Services;

public class AuthUserResolver : IAuthUserResolver
{
    private readonly ICustomerRepository _customers;
    private readonly ITechnicianRepository _technicians;

    public AuthUserResolver(ICustomerRepository customers, ITechnicianRepository technicians)
    {
        _customers = customers;
        _technicians = technicians;
    }

    public async Task<UserInfoDto> ResolveAsync(AuthIdentity identity, CancellationToken ct = default)
    {
        var role = identity.Roles.FirstOrDefault() ?? AppRoles.Customer;
        Guid? profileId = null;
        string? phone = string.IsNullOrWhiteSpace(identity.Phone) ? null : identity.Phone;

        if (role == AppRoles.Technician)
        {
            var technician = await _technicians.GetByUserIdAsync(identity.Id, ct)
                             ?? throw new ForbiddenAppException("ملف الفني مش موجود.");
            if (technician.IsSuspended)
                throw new ForbiddenAppException("حسابك موقوف. كلم دعم ظبط.");
            profileId = technician.Id;
        }
        else if (role == AppRoles.Customer)
        {
            var customer = await _customers.GetByUserIdAsync(identity.Id, ct)
                           ?? throw new ForbiddenAppException("ملف العميل مش موجود.");
            if (customer.IsBlocked)
                throw new ForbiddenAppException("حسابك محظور. كلم دعم ظبط.");
            profileId = customer.Id;
            phone = customer.DefaultPhone();
        }

        return new UserInfoDto(identity.Id, identity.FullName, identity.Email, phone, role, profileId);
    }
}
