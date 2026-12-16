using Zabbat.Application.Features.Auth.Models;
using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Auth.Interfaces;

/// <summary>Creating, storing and verifying an OTP code. One responsibility.</summary>
public interface IOtpService
{
    /// <summary>
    /// Generates a code, sends it on the channel configured for this purpose, and returns the code.
    /// Throws with a clear message if sending fails.
    /// </summary>
    Task<string> IssueAsync(Guid userId, OtpDestination destination, OtpPurpose purpose, CancellationToken ct = default);

    /// <summary>
    /// Throws ValidationAppException if the code is wrong or expired.
    /// If <paramref name="expectedDestination"/> is set, the code must have been sent to that same destination.
    /// </summary>
    Task ValidateAsync(Guid userId, string code, OtpPurpose purpose, string? expectedDestination = null, CancellationToken ct = default);
}
