using Microsoft.Extensions.Options;
using Zabbat.Application.Abstractions.Persistence;
using Zabbat.Application.Configuration;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Auth.Interfaces;
using Zabbat.Application.Features.Auth.Models;
using Zabbat.Application.Features.Customers.DTOs;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Customers.Services;

/// <summary>
/// Changing the customer's email with an OTP code sent to the new email, in one transaction together with Identity.
/// </summary>
public class CustomerContactChangeService : ICustomerContactChangeService
{
    private readonly ICustomerContext _context;
    private readonly ICustomerRepository _customers;
    private readonly ICustomerProfileService _profile;
    private readonly IIdentityService _identity;
    private readonly IOtpService _otpService;
    private readonly IUnitOfWork _unitOfWork;
    private readonly OtpOptions _otpOptions;

    public CustomerContactChangeService(
        ICustomerContext context,
        ICustomerRepository customers,
        ICustomerProfileService profile,
        IIdentityService identity,
        IOtpService otpService,
        IUnitOfWork unitOfWork,
        IOptions<OtpOptions> otpOptions)
    {
        _context = context;
        _customers = customers;
        _profile = profile;
        _identity = identity;
        _otpService = otpService;
        _unitOfWork = unitOfWork;
        _otpOptions = otpOptions.Value;
    }

    public async Task<OtpChallengeDto> RequestEmailChangeAsync(RequestEmailChangeRequest request, CancellationToken ct = default)
    {
        var customer = await _context.RequireCurrentAsync(ct);
        var email = NormalizeEmail(request.NewEmail);

        if (email == customer.Email)
            throw new ValidationAppException("ده إيميلك الحالي بالفعل.");

        await EnsureEmailFreeAsync(email, customer.UserId, ct);

        // The code is bound to the new email, and the configured channel decides whether it goes to that email or to the account's mobile
        var code = await _otpService.IssueAsync(
            customer.UserId,
            new OtpDestination(customer.DefaultPhone() ?? string.Empty, email, email),
            OtpPurpose.ChangeEmail,
            ct);

        return new OtpChallengeDto(_otpOptions.ExpiryMinutes, _otpOptions.ReturnInResponse ? code : null);
    }

    public async Task<CustomerDto> VerifyEmailChangeAsync(VerifyEmailChangeRequest request, CancellationToken ct = default)
    {
        var customer = await _context.RequireCurrentAsync(ct);
        var email = NormalizeEmail(request.NewEmail);

        await EnsureEmailFreeAsync(email, customer.UserId, ct);
        await _otpService.ValidateAsync(customer.UserId, request.Code, OtpPurpose.ChangeEmail, email, ct);

        await _unitOfWork.ExecuteInTransactionAsync(async token =>
        {
            var updated = await _identity.UpdateEmailAsync(customer.UserId, email, token);
            if (!updated.Succeeded)
                throw new ConflictAppException(updated.Error ?? "Could not update the email.");

            customer.Email = email;
            _customers.Update(customer);
            await _unitOfWork.SaveChangesAsync(token);
        }, ct);

        return await _profile.GetCurrentAsync(ct);
    }

    private static string NormalizeEmail(string? value)
    {
        var email = (value ?? string.Empty).Trim().ToLowerInvariant();
        var at = email.IndexOf('@');
        if (at <= 0 || at == email.Length - 1 || !email[(at + 1)..].Contains('.') || email.Length < 6)
            throw new ValidationAppException("الإيميل مش صحيح.");
        return email;
    }

    private async Task EnsureEmailFreeAsync(string email, Guid userId, CancellationToken ct)
    {
        var existing = await _identity.FindByEmailAsync(email, ct);
        if (existing is not null && existing.Id != userId)
            throw new ConflictAppException("الإيميل ده مستخدم في حساب تاني.");
    }
}
