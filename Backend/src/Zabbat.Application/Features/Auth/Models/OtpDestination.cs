namespace Zabbat.Application.Features.Auth.Models;

/// <summary>
/// The destination the code can be sent to. The channel configured for the purpose decides whether it goes to the mobile or the email,
/// and <see cref="Value"/> is the value the code is bound to (the registration number, the new number, or the new email).
/// </summary>
public sealed record OtpDestination(string Phone, string? Email = null, string? VerifyValue = null)
{
    /// <summary>The value the code is verified against. When unset it is the mobile number.</summary>
    public string Value => string.IsNullOrWhiteSpace(VerifyValue) ? Phone : VerifyValue!;
}
