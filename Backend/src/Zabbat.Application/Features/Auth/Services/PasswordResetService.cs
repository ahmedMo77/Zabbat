using Microsoft.Extensions.Options;
using Zabbat.Application.Configuration;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Auth.DTOs;
using Zabbat.Application.Features.Auth.Interfaces;
using Zabbat.Application.Features.Auth.Models;
using Zabbat.Application.Features.Customers.DTOs;
using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Auth.Services;

/// <summary>
/// Password recovery by a code sent to the email. It works the same way for customers and technicians,
/// and no response ever says whether that email is registered.
/// </summary>
public class PasswordResetService : IPasswordResetService
{
    private readonly IIdentityService _identity;
    private readonly IOtpService _otpService;
    private readonly OtpOptions _otpOptions;

    public PasswordResetService(IIdentityService identity, IOtpService otpService, IOptions<OtpOptions> otpOptions)
    {
        _identity = identity;
        _otpService = otpService;
        _otpOptions = otpOptions.Value;
    }

    public async Task<OtpChallengeDto> RequestAsync(PasswordResetRequestDto request, CancellationToken ct = default)
    {
        var email = NormalizeEmail(request.Email);

        var user = await _identity.FindByEmailAsync(email, ct);

        // Exactly the same response when there is no account with this email - so nobody can learn who is registered
        if (user is null)
            return new OtpChallengeDto(_otpOptions.ExpiryMinutes, null);

        var code = await _otpService.IssueAsync(
            user.Id,
            new OtpDestination(user.Phone ?? string.Empty, email, email),
            OtpPurpose.ResetPassword,
            ct);

        return new OtpChallengeDto(_otpOptions.ExpiryMinutes, _otpOptions.ReturnInResponse ? code : null);
    }

    public async Task<MessageResponse> ConfirmAsync(PasswordResetConfirmRequest request, CancellationToken ct = default)
    {
        var email = NormalizeEmail(request.Email);

        if (string.IsNullOrWhiteSpace(request.Code))
            throw new ValidationAppException("اكتب الكود اللي وصلك على الإيميل.");

        if (string.IsNullOrWhiteSpace(request.NewPassword) || request.NewPassword.Length < 6)
            throw new ValidationAppException("الباسورد الجديد لازم يكون 6 حروف أو أرقام على الأقل.");

        var user = await _identity.FindByEmailAsync(email, ct)
                   ?? throw new ValidationAppException("الكود غلط أو انتهت صلاحيته. اطلب كود جديد.");

        await _otpService.ValidateAsync(user.Id, request.Code, OtpPurpose.ResetPassword, email, ct);

        var reset = await _identity.ResetPasswordAsync(user.Id, request.NewPassword, ct);
        if (!reset.Succeeded)
            throw new ValidationAppException(reset.Error ?? "Could not change the password. Try again.");

        return new MessageResponse("The password has been changed. You can sign in with the new password.");
    }

    private static string NormalizeEmail(string? email)
    {
        if (string.IsNullOrWhiteSpace(email) || !email.Contains('@'))
            throw new ValidationAppException("الإيميل مش صحيح.");

        return email.Trim().ToLowerInvariant();
    }
}
