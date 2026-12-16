namespace Zabbat.Application.Abstractions.Security;

/// <summary>The user behind the current request (read from the JWT).</summary>
public interface ICurrentUser
{
    Guid? UserId { get; }
    string? Email { get; }
    bool IsAuthenticated { get; }
    bool IsInRole(string role);
}
