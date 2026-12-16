using Zabbat.Application.Features.AdminSecurity.DTOs;

namespace Zabbat.Application.Features.AdminSecurity.Interfaces;

/// <summary>
/// An admin sets a new temporary password for an account. The code by email stays the normal route for the account owner;
/// this is the way back in when that email is inaccessible.
/// </summary>
public interface IAdminPasswordResetService
{
    Task<AdminPasswordResetResponse> ResetCustomerAsync(Guid customerId, CancellationToken ct = default);
    Task<AdminPasswordResetResponse> ResetTechnicianAsync(Guid technicianId, CancellationToken ct = default);
}
