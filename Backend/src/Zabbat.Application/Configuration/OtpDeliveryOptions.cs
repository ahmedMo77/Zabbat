using Zabbat.Domain.Enums;

namespace Zabbat.Application.Configuration;

/// <summary>The supported channel names. Any other name is treated as invalid configuration.</summary>
public static class OtpChannels
{
    public const string Console = "Console";
    public const string Email = "Email";
    public const string Smtp = "Smtp";
    public const string Sms = "Sms";
}

/// <summary>
/// Delivery settings for the code: one channel per purpose (Register / ResetPassword / ChangePhone / ChangeEmail).
/// So moving registration from SMS to email is a settings change, not a code change.
/// </summary>
public class OtpDeliveryOptions
{
    public const string SectionName = "Otp:Delivery";

    /// <summary>The default channel for any purpose that has no channel of its own.</summary>
    public string DefaultChannel { get; set; } = OtpChannels.Console;

    /// <summary>A channel per purpose, keyed by the <see cref="OtpPurpose"/> name.</summary>
    public Dictionary<string, string> Channels { get; set; } = new();

    public OtpEmailOptions Email { get; set; } = new();

    public OtpSmtpOptions Smtp { get; set; } = new();

    /// <summary>The effective channel for this purpose: its own if set, otherwise the default.</summary>
    public string ResolveChannel(OtpPurpose purpose)
    {
        var key = purpose.ToString();

        foreach (var pair in Channels)
        {
            if (string.Equals(pair.Key, key, StringComparison.OrdinalIgnoreCase) &&
                !string.IsNullOrWhiteSpace(pair.Value))
            {
                return pair.Value.Trim();
            }
        }

        return string.IsNullOrWhiteSpace(DefaultChannel) ? OtpChannels.Console : DefaultChannel.Trim();
    }
}

/// <summary>Settings for sending the code by email (Resend over the HTTPS API).</summary>
public class OtpEmailOptions
{
    public string Provider { get; set; } = "Resend";

    /// <summary>The API key. It goes in the <c>Otp__Delivery__Email__ApiKey</c> environment variable, not in appsettings.</summary>
    public string ApiKey { get; set; } = string.Empty;

    /// <summary>The sender address, which must be on a domain verified in Resend.</summary>
    public string FromAddress { get; set; } = string.Empty;

    public string FromName { get; set; } = "Zabbat";

    public string BaseUrl { get; set; } = "https://api.resend.com";

    public int TimeoutSeconds { get; set; } = 15;

    public bool IsConfigured =>
        !string.IsNullOrWhiteSpace(ApiKey) && !string.IsNullOrWhiteSpace(FromAddress);
}

/// <summary>Settings for sending the code over plain SMTP (Gmail SMTP or any provider).</summary>
public class OtpSmtpOptions
{
    public string Host { get; set; } = string.Empty;
    public int Port { get; set; } = 587;

    /// <summary>The user name. If empty, mail is sent without signing in (an internal relay).</summary>
    public string User { get; set; } = string.Empty;

    /// <summary>The password or App Password. It goes in the <c>Otp__Delivery__Smtp__Password</c> environment variable.</summary>
    public string Password { get; set; } = string.Empty;

    public string FromAddress { get; set; } = string.Empty;
    public string FromName { get; set; } = "Zabbat";

    /// <summary>STARTTLS. Gmail needs this true on port 587.</summary>
    public bool EnableSsl { get; set; } = true;

    public int TimeoutSeconds { get; set; } = 20;

    public bool IsConfigured =>
        !string.IsNullOrWhiteSpace(Host) && Port > 0 && !string.IsNullOrWhiteSpace(FromAddress);

    public bool HasCredentials => !string.IsNullOrWhiteSpace(User) || !string.IsNullOrWhiteSpace(Password);
}
