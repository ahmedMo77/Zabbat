namespace Zabbat.Application.Abstractions.Security;

/// <summary>
/// A limit on failed login attempts per IP: after a number of wrong attempts in a short window, that network is blocked temporarily.
/// (The account lockout itself lives in Identity, and this is extra protection at the network level.)
/// </summary>
public interface ILoginThrottle
{
    bool IsBlocked(string ip);
    void RecordFailure(string ip);
    void Reset(string ip);
}
