using Zabbat.Application.Features.Auth.DTOs;
using Zabbat.Application.Features.Customers.DTOs;

namespace Zabbat.Application.Features.Auth.Interfaces;

/// <summary>Password recovery by a code sent to the email (for customers and technicians).</summary>
public interface IPasswordResetService
{
    /// <summary>Sends a code to the email. Returns the same response if the email does not exist (no account leakage).</summary>
    Task<OtpChallengeDto> RequestAsync(PasswordResetRequestDto request, CancellationToken ct = default);

    /// <summary>Verifies the code and sets the new password.</summary>
    Task<MessageResponse> ConfirmAsync(PasswordResetConfirmRequest request, CancellationToken ct = default);
}

/// <summary>Changes the password while signed in.</summary>
public interface IPasswordChangeService
{
    Task<MessageResponse> ChangeAsync(ChangePasswordRequest request, CancellationToken ct = default);
}
