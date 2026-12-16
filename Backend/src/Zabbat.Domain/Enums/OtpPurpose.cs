namespace Zabbat.Domain.Enums;

/// <summary>
/// The purposes of an OTP code: confirming a new account, password recovery, and changing the email
/// (the identity used to sign in). Changing the mobile is a contact number without a code.
/// </summary>
public enum OtpPurpose
{
    ResetPassword = 0,
    ChangeEmail = 1,

    /// <summary>Sent when a customer registers; the account works only after it is confirmed.</summary>
    Register = 2
}
