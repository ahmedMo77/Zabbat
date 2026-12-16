namespace Zabbat.Application.Abstractions.Security;

/// <summary>
/// A cap on the number of OTP codes sent to the same number/email, and on the number of verification attempts for the same user.
/// Throws TooManyRequestsAppException when the limit is exceeded.
/// </summary>
public interface IOtpThrottle
{
    /// <summary>Before sending a new code to this destination.</summary>
    void CheckSend(string destination);

    /// <summary>Before verifying a code for this user.</summary>
    void CheckVerify(Guid userId);
}
