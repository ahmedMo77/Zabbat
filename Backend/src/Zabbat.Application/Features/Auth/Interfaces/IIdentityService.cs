namespace Zabbat.Application.Features.Auth.Interfaces;

/// <summary>The basic user data inside Identity.</summary>
public record AuthIdentity(
    Guid Id,
    string Email,
    string Phone,
    string FullName,
    bool IsPhoneVerified,
    IReadOnlyList<string> Roles,
    bool MustChangePassword = false,
    bool EmailConfirmed = true);

/// <summary>The phone is optional: a customer registers without one, and a technician is created by the admin with one.</summary>
public record CreateIdentityUserInput(
    string Email,
    string? Phone,
    string Password,
    string FullName,
    string Role,
    bool IsPhoneVerified);

/// <summary>The result of a login attempt: success / account temporarily locked / wrong credentials.</summary>
public record LoginCheckResult(bool Succeeded, bool LockedOut, AuthIdentity? Identity)
{
    public static LoginCheckResult Ok(AuthIdentity identity) => new(true, false, identity);
    public static LoginCheckResult Fail() => new(false, false, null);
    public static LoginCheckResult Locked() => new(false, true, null);
}

public record IdentityResultInfo(bool Succeeded, Guid? UserId, string? Error)
{
    public static IdentityResultInfo Ok(Guid userId) => new(true, userId, null);
    public static IdentityResultInfo Fail(string error) => new(false, null, error);
}

/// <summary>All ASP.NET Core Identity work is confined here; the implementation lives in Infrastructure.</summary>
public interface IIdentityService
{
    Task<IdentityResultInfo> CreateUserAsync(CreateIdentityUserInput input, CancellationToken ct = default);

    /// <summary>Creates the account with the email still unconfirmed, so a code has to be confirmed before signing in.</summary>
    Task<IdentityResultInfo> CreateUnconfirmedUserAsync(CreateIdentityUserInput input, CancellationToken ct = default);

    /// <summary>Marks the email confirmed after the code sent at registration was accepted.</summary>
    Task<IdentityResultInfo> ConfirmEmailAsync(Guid userId, CancellationToken ct = default);

    /// <summary>Registering again before confirming replaces the name and the password of the same account.</summary>
    Task<IdentityResultInfo> UpdateUnconfirmedUserAsync(Guid userId, string fullName, string password, CancellationToken ct = default);

    /// <summary>Verifies the password with a failed-attempt counter (Identity lockout). Login is by email only.</summary>
    Task<LoginCheckResult> ValidateCredentialsAsync(string email, string password, CancellationToken ct = default);

    Task<AuthIdentity?> FindByIdAsync(Guid userId, CancellationToken ct = default);
    Task<AuthIdentity?> FindByEmailAsync(string email, CancellationToken ct = default);

    /// <summary>Changes the email after it is confirmed by an OTP code (this changes the UserName too, since that is the email).</summary>
    Task<IdentityResultInfo> UpdateEmailAsync(Guid userId, string email, CancellationToken ct = default);

    /// <summary>A new password after confirming the reset code. This also clears the account lockout.</summary>
    Task<IdentityResultInfo> ResetPasswordAsync(Guid userId, string newPassword, CancellationToken ct = default);

    /// <summary>Changes the password using the current one (for customers and technicians).</summary>
    Task<IdentityResultInfo> ChangePasswordAsync(Guid userId, string currentPassword, string newPassword, CancellationToken ct = default);
}
