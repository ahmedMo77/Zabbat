using Zabbat.Application.Features.Auth.Models;
using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Auth.Interfaces;

/// <summary>
/// Sends the OTP code on the channel configured for the purpose (Console / Email / SMS).
/// If sending fails it throws with a clear message instead of returning a fake success.
/// </summary>
public interface IOtpSender
{
    Task SendAsync(OtpPurpose purpose, OtpDestination destination, string code, CancellationToken ct = default);
}

/// <summary>The channel works with any destination: a mobile number, an email, or whatever is available (such as the log channel).</summary>
public enum OtpAddressKind
{
    Phone = 0,
    Email = 1,
    Any = 2
}

/// <summary>A single delivery channel (provider). Every new provider implements this interface and registers in DI.</summary>
public interface IOtpChannelSender
{
    /// <summary>The channel name as written in <c>Otp:Delivery:Channels</c>: Console / Email / Smtp / Sms.</summary>
    string Channel { get; }

    /// <summary>The destination kind the channel uses, from <see cref="OtpDestination"/>.</summary>
    OtpAddressKind AddressKind { get; }

    /// <summary>Sends the code to the final destination (a mobile number or an email) or throws if it fails.</summary>
    Task SendAsync(string address, string code, CancellationToken ct = default);
}
