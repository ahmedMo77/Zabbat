using Microsoft.AspNetCore.Identity;

namespace Zabbat.Infrastructure.Identity;

/// <summary>The system user. Identity owns the password and the sign-in.</summary>
public class AppUser : IdentityUser<Guid>
{
    public string FullName { get; set; } = string.Empty;
    public bool IsPhoneVerified { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    /// <summary>Must change the password before using anything else (set for the admin account seeded from environment variables).</summary>
    public bool MustChangePassword { get; set; }

    /// <summary>The last time the password was changed.</summary>
    public DateTime? PasswordChangedAt { get; set; }
}
