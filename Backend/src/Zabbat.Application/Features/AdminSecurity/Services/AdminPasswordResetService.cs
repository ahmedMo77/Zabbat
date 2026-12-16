using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.AdminSecurity.DTOs;
using Zabbat.Application.Features.AdminSecurity.Interfaces;
using Zabbat.Application.Features.Auth.Interfaces;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Application.Features.Technicians.Interfaces;
using Zabbat.Application.Support;

namespace Zabbat.Application.Features.AdminSecurity.Services;

/// <summary>
/// The admin issues a temporary password from the panel, reads it once and passes it to the account owner.
/// The password itself is never stored anywhere except as a hash inside Identity.
/// </summary>
public class AdminPasswordResetService : IAdminPasswordResetService
{
    private readonly ICustomerRepository _customers;
    private readonly ITechnicianRepository _technicians;
    private readonly IIdentityService _identity;

    public AdminPasswordResetService(
        ICustomerRepository customers,
        ITechnicianRepository technicians,
        IIdentityService identity)
    {
        _customers = customers;
        _technicians = technicians;
        _identity = identity;
    }

    public async Task<AdminPasswordResetResponse> ResetCustomerAsync(Guid customerId, CancellationToken ct = default)
    {
        var customer = await _customers.GetByIdAsync(customerId, ct)
                       ?? throw new NotFoundAppException("العميل مش موجود.");

        return await ResetAsync(customer.Id, customer.UserId, customer.Email, ct);
    }

    public async Task<AdminPasswordResetResponse> ResetTechnicianAsync(Guid technicianId, CancellationToken ct = default)
    {
        var technician = await _technicians.GetByIdAsync(technicianId, ct)
                         ?? throw new NotFoundAppException("الفني مش موجود.");

        return await ResetAsync(technician.Id, technician.UserId, technician.Email, ct);
    }

    private async Task<AdminPasswordResetResponse> ResetAsync(Guid profileId, Guid userId, string email, CancellationToken ct)
    {
        var temporaryPassword = PasswordGenerator.GenerateTemporary();

        // The reset also clears any lockout, so an account locked after failed attempts can sign in again
        var reset = await _identity.ResetPasswordAsync(userId, temporaryPassword, ct);

        if (!reset.Succeeded)
            throw new ValidationAppException(reset.Error ?? "Could not reset the password. Try again.");

        return new AdminPasswordResetResponse(profileId, email, temporaryPassword);
    }
}
