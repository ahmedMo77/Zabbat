using Microsoft.Extensions.Options;
using Zabbat.Application.Abstractions.Persistence;
using Zabbat.Application.Abstractions.Security;
using Zabbat.Application.Configuration;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Auth.Interfaces;
using Zabbat.Application.Features.Auth.Models;
using Zabbat.Application.Support;
using Zabbat.Domain.Entities;
using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Auth.Services;

public class OtpService : IOtpService
{
    private readonly IOtpRepository _otps;
    private readonly IOtpSender _sender;
    private readonly IUnitOfWork _unitOfWork;
    private readonly IOtpThrottle _throttle;
    private readonly OtpOptions _options;

    public OtpService(IOtpRepository otps, IOtpSender sender, IUnitOfWork unitOfWork, IOtpThrottle throttle, IOptions<OtpOptions> options)
    {
        _otps = otps;
        _sender = sender;
        _unitOfWork = unitOfWork;
        _throttle = throttle;
        _options = options.Value;
    }

    public async Task<string> IssueAsync(Guid userId, OtpDestination destination, OtpPurpose purpose, CancellationToken ct = default)
    {
        // The send limit is tied to the value the code is verified against (a number or an email), exactly as before
        _throttle.CheckSend(destination.Value);

        var code = PasswordGenerator.GenerateOtp(_options.Length);

        await _otps.AddAsync(new OtpCode
        {
            UserId = userId,
            Phone = destination.Phone ?? string.Empty,
            Destination = destination.Value,
            Code = code,
            Purpose = purpose,
            ExpiresAt = DateTime.UtcNow.AddMinutes(_options.ExpiryMinutes)
        }, ct);

        await _unitOfWork.SaveChangesAsync(ct);

        // If the channel fails, the exception reaches the user with a clear message. The code stays stored and unused,
        // and a new request generates a new code (no code is ever sent without being stored first).
        await _sender.SendAsync(purpose, destination, code, ct);
        return code;
    }

    public async Task ValidateAsync(Guid userId, string code, OtpPurpose purpose, string? expectedDestination = null, CancellationToken ct = default)
    {
        _throttle.CheckVerify(userId);

        var otp = await _otps.GetLatestActiveAsync(userId, purpose, ct)
                  ?? throw new ValidationAppException("الكود انتهت صلاحيته. اطلب كود جديد.");

        if (otp.Attempts >= _options.MaxAttempts)
            throw new ValidationAppException("خلصت عدد المحاولات. اطلب كود جديد.");

        // The code is bound to the destination it was sent to, so a code sent to one number cannot change a different one
        if (expectedDestination is not null &&
            !string.Equals(otp.Destination, expectedDestination, StringComparison.Ordinal))
        {
            otp.Attempts++;
            _otps.Update(otp);
            await _unitOfWork.SaveChangesAsync(ct);
            throw new ValidationAppException("الكود مش متطابق مع البيانات الجديدة. اطلب كود جديد.");
        }

        if (!string.Equals(otp.Code, (code ?? string.Empty).Trim(), StringComparison.Ordinal))
        {
            otp.Attempts++;
            _otps.Update(otp);
            await _unitOfWork.SaveChangesAsync(ct);
            throw new ValidationAppException("الكود غلط.");
        }

        otp.ConsumedAt = DateTime.UtcNow;
        _otps.Update(otp);
        await _unitOfWork.SaveChangesAsync(ct);
    }
}
