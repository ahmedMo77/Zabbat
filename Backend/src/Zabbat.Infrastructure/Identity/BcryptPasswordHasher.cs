using Microsoft.AspNetCore.Identity;
using BCrypt.Net;

namespace Zabbat.Infrastructure.Identity;

/// <summary>
/// Password hashing with bcrypt. Old accounts hashed with PBKDF2 (Identity's default)
/// still verify normally, and are rehashed to bcrypt the first time their owner signs in - so nobody is locked out of their account.
/// </summary>
public class BcryptPasswordHasher : IPasswordHasher<AppUser>
{
    /// <summary>The work factor: 12 rounds. Each round doubles the intentional delay, which makes guessing a password expensive.</summary>
    private const int WorkFactor = 12;

    private readonly PasswordHasher<AppUser> _pbkdf2 = new();

    public string HashPassword(AppUser user, string password) =>
        BCrypt.Net.BCrypt.HashPassword(password, WorkFactor);

    public PasswordVerificationResult VerifyHashedPassword(AppUser user, string hashedPassword, string providedPassword)
    {
        if (string.IsNullOrEmpty(hashedPassword) || string.IsNullOrEmpty(providedPassword))
            return PasswordVerificationResult.Failed;

        // bcrypt hashes start with $2a$ / $2b$ / $2y$
        if (hashedPassword.StartsWith("$2", StringComparison.Ordinal))
        {
            try
            {
                return BCrypt.Net.BCrypt.Verify(providedPassword, hashedPassword)
                    ? PasswordVerificationResult.Success
                    : PasswordVerificationResult.Failed;
            }
            catch (SaltParseException)
            {
                return PasswordVerificationResult.Failed;
            }
        }

        // The old Identity hash (PBKDF2): we verify it and ask for a rehash with bcrypt
        var legacy = _pbkdf2.VerifyHashedPassword(user, hashedPassword, providedPassword);

        return legacy == PasswordVerificationResult.Failed
            ? PasswordVerificationResult.Failed
            : PasswordVerificationResult.SuccessRehashNeeded;
    }
}
