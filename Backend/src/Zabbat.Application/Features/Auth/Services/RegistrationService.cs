using Microsoft.Extensions.Options;
using Zabbat.Application.Abstractions.Persistence;
using Zabbat.Application.Configuration;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Auth.DTOs;
using Zabbat.Application.Features.Auth.Interfaces;
using Zabbat.Application.Features.Auth.Models;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Application.Support;
using Zabbat.Domain.Constants;
using Zabbat.Domain.Entities;
using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Auth.Services;

/// <summary>
/// Customer registration: the account is created with the email unconfirmed and a code is sent to that email
/// through the same delivery router the password reset uses. No token is issued until the code is confirmed.
/// </summary>
public class RegistrationService : IRegistrationService
{
    private readonly IIdentityService _identity;
    private readonly ICustomerRepository _customers;
    private readonly IAuthSessionFactory _sessions;
    private readonly IOtpService _otps;
    private readonly IUnitOfWork _unitOfWork;
    private readonly OtpOptions _otpOptions;

    public RegistrationService(
        IIdentityService identity,
        ICustomerRepository customers,
        IAuthSessionFactory sessions,
        IOtpService otps,
        IUnitOfWork unitOfWork,
        IOptions<OtpOptions> otpOptions)
    {
        _identity = identity;
        _customers = customers;
        _sessions = sessions;
        _otps = otps;
        _unitOfWork = unitOfWork;
        _otpOptions = otpOptions.Value;
    }

    public async Task<RegisterChallengeResponse> RegisterAsync(RegisterRequest request, CancellationToken ct = default)
    {
        Validate(request);

        var email = request.Email.Trim().ToLowerInvariant();
        var fullName = request.FullName.Trim();

        var existing = await _identity.FindByEmailAsync(email, ct);

        if (existing is not null)
        {
            if (existing.EmailConfirmed)
                throw new ConflictAppException("فيه حساب مسجل بالإيميل ده بالفعل.");

            // The account exists but was never confirmed: replace the name and the password, then send a fresh code
            var updated = await _identity.UpdateUnconfirmedUserAsync(existing.Id, fullName, request.Password, ct);

            if (!updated.Succeeded)
                throw new ValidationAppException(updated.Error ?? "Could not update the account.");

            var profile = await _customers.GetByUserIdAsync(existing.Id, ct);

            if (profile is not null && profile.FullName != fullName)
            {
                profile.FullName = fullName;
                _customers.Update(profile);
                await _unitOfWork.SaveChangesAsync(ct);
            }

            await IssueCodeAsync(existing.Id, email, ct);

            return Challenge();
        }

        var created = await _identity.CreateUnconfirmedUserAsync(
            new CreateIdentityUserInput(email, null, request.Password, fullName, AppRoles.Customer, true), ct);

        if (!created.Succeeded || created.UserId is null)
            throw new ConflictAppException(created.Error ?? "Could not create the account.");

        await _customers.AddAsync(new CustomerProfile
        {
            UserId = created.UserId.Value,
            FullName = fullName,
            Email = email
        }, ct);

        await _unitOfWork.SaveChangesAsync(ct);

        await IssueCodeAsync(created.UserId.Value, email, ct);

        return Challenge();
    }

    public async Task<AuthResponse> ConfirmAsync(ConfirmRegistrationRequest request, CancellationToken ct = default)
    {
        var email = NormalizeEmail(request.Email);

        var identity = await _identity.FindByEmailAsync(email, ct)
                       ?? throw new ValidationAppException("الكود غلط أو انتهت صلاحيته. اطلب كود جديد.");

        // An account that is already confirmed must never get a session from here: no code was issued for it,
        // so accepting one would let anyone holding an email address take the account over.
        if (identity.EmailConfirmed)
            throw new ConflictAppException("الإيميل ده متأكد بالفعل. سجّل دخول بالباسورد.");

        // The code is validated on every call, in this same request, before any token exists
        await _otps.ValidateAsync(identity.Id, request.Code, OtpPurpose.Register, email, ct);

        var confirmed = await _identity.ConfirmEmailAsync(identity.Id, ct);

        if (!confirmed.Succeeded)
            throw new AppException(confirmed.Error ?? "Could not confirm the email.", 500);

        var user = await _identity.FindByIdAsync(identity.Id, ct)
                   ?? throw new AppException("مش قادرين نحمّل الحساب بعد التأكيد. جرّب تسجّل دخول.", 500);

        return await _sessions.CreateAsync(user, ct);
    }

    public async Task<RegisterChallengeResponse> ResendAsync(ResendRegistrationRequest request, CancellationToken ct = default)
    {
        var email = NormalizeEmail(request.Email);
        var identity = await _identity.FindByEmailAsync(email, ct);

        // Same answer whether or not the account exists, and whether or not it is already confirmed
        if (identity is not null && !identity.EmailConfirmed)
            await IssueCodeAsync(identity.Id, email, ct);

        return Challenge();
    }

    private Task IssueCodeAsync(Guid userId, string email, CancellationToken ct) =>
        _otps.IssueAsync(userId, new OtpDestination(string.Empty, email, email), OtpPurpose.Register, ct);

    private RegisterChallengeResponse Challenge() =>
        new(true, _otpOptions.ExpiryMinutes);

    private static string NormalizeEmail(string? value)
    {
        var email = (value ?? string.Empty).Trim().ToLowerInvariant();
        var at = email.IndexOf('@');
        if (at <= 0 || at == email.Length - 1 || !email[(at + 1)..].Contains('.') || email.Length < 6)
            throw new ValidationAppException("الإيميل مش صحيح.");
        return email;
    }

    private static void Validate(RegisterRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.FullName) || request.FullName.Trim().Length < 3)
            throw new ValidationAppException("اكتب اسمك بالكامل.");

        if (string.IsNullOrWhiteSpace(request.Email) || !request.Email.Contains('@') || request.Email.Length < 6)
            throw new ValidationAppException("الإيميل مش صحيح.");

        if (string.IsNullOrWhiteSpace(request.Password) || request.Password.Length < 6)
            throw new ValidationAppException("الباسورد لازم يكون 6 حروف أو أرقام على الأقل.");
    }
}
