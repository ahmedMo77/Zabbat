namespace Zabbat.Application.Features.AdminSecurity.DTOs;

/// <summary>
/// The answer to an admin password reset: the temporary password is shown once, here, and is never stored or returned again.
/// The same shape is used for customers and technicians.
/// </summary>
public record AdminPasswordResetResponse(Guid Id, string Email, string TemporaryPassword);
