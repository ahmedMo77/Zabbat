using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Zabbat.Application.Support;
using Zabbat.Application.Abstractions.Persistence;
using Zabbat.Application.Abstractions.Security;
using Zabbat.Application.Features.Auth.Interfaces;

namespace Zabbat.Infrastructure.Identity;

public class IdentityService : IIdentityService
{
    private readonly UserManager<AppUser> _users;

    public IdentityService(UserManager<AppUser> users) => _users = users;

    public Task<IdentityResultInfo> CreateUserAsync(CreateIdentityUserInput input, CancellationToken ct = default) =>
        CreateAsync(input, emailConfirmed: true, ct);

    public Task<IdentityResultInfo> CreateUnconfirmedUserAsync(CreateIdentityUserInput input, CancellationToken ct = default) =>
        CreateAsync(input, emailConfirmed: false, ct);

    public async Task<IdentityResultInfo> ConfirmEmailAsync(Guid userId, CancellationToken ct = default)
    {
        var user = await _users.FindByIdAsync(userId.ToString());
        if (user is null) return IdentityResultInfo.Fail("المستخدم مش موجود.");

        if (user.EmailConfirmed) return IdentityResultInfo.Ok(user.Id);

        user.EmailConfirmed = true;
        var update = await _users.UpdateAsync(user);
        return update.Succeeded
            ? IdentityResultInfo.Ok(user.Id)
            : IdentityResultInfo.Fail(string.Join(" | ", update.Errors.Select(e => e.Description)));
    }

    public async Task<IdentityResultInfo> UpdateUnconfirmedUserAsync(Guid userId, string fullName, string password, CancellationToken ct = default)
    {
        var user = await _users.FindByIdAsync(userId.ToString());
        if (user is null) return IdentityResultInfo.Fail("المستخدم مش موجود.");

        if (user.EmailConfirmed)
            return IdentityResultInfo.Fail("فيه حساب مسجل بالإيميل ده بالفعل.");

        user.FullName = fullName;
        var update = await _users.UpdateAsync(user);
        if (!update.Succeeded)
            return IdentityResultInfo.Fail(string.Join(" | ", update.Errors.Select(e => e.Description)));

        var token = await _users.GeneratePasswordResetTokenAsync(user);
        var reset = await _users.ResetPasswordAsync(user, token, password);
        return reset.Succeeded
            ? IdentityResultInfo.Ok(user.Id)
            : IdentityResultInfo.Fail(string.Join(" | ", reset.Errors.Select(e => e.Description)));
    }

    private async Task<IdentityResultInfo> CreateAsync(CreateIdentityUserInput input, bool emailConfirmed, CancellationToken ct)
    {
        var email = input.Email.Trim().ToLowerInvariant();

        if (await _users.FindByEmailAsync(email) is not null)
            return IdentityResultInfo.Fail("فيه حساب مسجل بالإيميل ده بالفعل.");

        var phone = string.IsNullOrWhiteSpace(input.Phone) ? null : PhoneNumber.Normalize(input.Phone);

        if (phone is not null && await _users.Users.AnyAsync(u => u.PhoneNumber == phone, ct))
            return IdentityResultInfo.Fail("An account is already registered with this mobile number.");

        var user = new AppUser
        {
            Id = Guid.NewGuid(),
            UserName = email,
            Email = email,
            PhoneNumber = phone,
            FullName = input.FullName,
            IsPhoneVerified = input.IsPhoneVerified,
            EmailConfirmed = emailConfirmed
        };

        var created = await _users.CreateAsync(user, input.Password);
        if (!created.Succeeded)
            return IdentityResultInfo.Fail(string.Join(" | ", created.Errors.Select(e => e.Description)));

        var role = await _users.AddToRoleAsync(user, input.Role);
        if (!role.Succeeded)
            return IdentityResultInfo.Fail(string.Join(" | ", role.Errors.Select(e => e.Description)));

        return IdentityResultInfo.Ok(user.Id);
    }

    public async Task<LoginCheckResult> ValidateCredentialsAsync(string identifier, string password, CancellationToken ct = default)
    {
        var user = await FindUserAsync(identifier, ct);
        if (user is null) return LoginCheckResult.Fail();

        if (await _users.IsLockedOutAsync(user)) return LoginCheckResult.Locked();

        var passwordOk = await _users.CheckPasswordAsync(user, password);
        if (!passwordOk)
        {
            // Identity's counter: after the allowed number of attempts the account is locked temporarily
            await _users.AccessFailedAsync(user);
            return LoginCheckResult.Fail();
        }

        await _users.ResetAccessFailedCountAsync(user);
        return LoginCheckResult.Ok(await ToAuthIdentityAsync(user));
    }

    public async Task<AuthIdentity?> FindByIdAsync(Guid userId, CancellationToken ct = default)
    {
        var user = await _users.FindByIdAsync(userId.ToString());
        return user is null ? null : await ToAuthIdentityAsync(user);
    }

    public async Task<AuthIdentity?> FindByEmailAsync(string email, CancellationToken ct = default)
    {
        if (string.IsNullOrWhiteSpace(email)) return null;

        var user = await _users.FindByEmailAsync(email.Trim().ToLowerInvariant());
        return user is null ? null : await ToAuthIdentityAsync(user);
    }

    public async Task<IdentityResultInfo> UpdateEmailAsync(Guid userId, string email, CancellationToken ct = default)
    {
        var user = await _users.FindByIdAsync(userId.ToString());
        if (user is null) return IdentityResultInfo.Fail("المستخدم مش موجود.");

        var normalized = email.Trim().ToLowerInvariant();

        var other = await _users.FindByEmailAsync(normalized);
        if (other is not null && other.Id != userId)
            return IdentityResultInfo.Fail("الإيميل ده مستخدم في حساب تاني.");

        // The UserName is the email, so the two change together
        var setEmail = await _users.SetEmailAsync(user, normalized);
        if (!setEmail.Succeeded)
            return IdentityResultInfo.Fail(string.Join(" | ", setEmail.Errors.Select(e => e.Description)));

        var setUserName = await _users.SetUserNameAsync(user, normalized);
        if (!setUserName.Succeeded)
            return IdentityResultInfo.Fail(string.Join(" | ", setUserName.Errors.Select(e => e.Description)));

        user.EmailConfirmed = true;
        var update = await _users.UpdateAsync(user);
        return update.Succeeded
            ? IdentityResultInfo.Ok(user.Id)
            : IdentityResultInfo.Fail(string.Join(" | ", update.Errors.Select(e => e.Description)));
    }

    public async Task<IdentityResultInfo> ResetPasswordAsync(Guid userId, string newPassword, CancellationToken ct = default)
    {
        var user = await _users.FindByIdAsync(userId.ToString());
        if (user is null) return IdentityResultInfo.Fail("المستخدم مش موجود.");

        var token = await _users.GeneratePasswordResetTokenAsync(user);
        var result = await _users.ResetPasswordAsync(user, token, newPassword);

        if (!result.Succeeded)
            return IdentityResultInfo.Fail(string.Join(" | ", result.Errors.Select(e => e.Description)));

        // The password was changed by a code sent to the email: the forced-change requirement is satisfied
        user.MustChangePassword = false;
        user.PasswordChangedAt = DateTime.UtcNow;
        await _users.UpdateAsync(user);

        // The owner of the new password should not stay locked out because of old attempts
        await _users.ResetAccessFailedCountAsync(user);
        await _users.SetLockoutEndDateAsync(user, null);

        return IdentityResultInfo.Ok(user.Id);
    }

    public async Task<IdentityResultInfo> ChangePasswordAsync(Guid userId, string currentPassword, string newPassword, CancellationToken ct = default)
    {
        var user = await _users.FindByIdAsync(userId.ToString());
        if (user is null) return IdentityResultInfo.Fail("المستخدم مش موجود.");

        var result = await _users.ChangePasswordAsync(user, currentPassword, newPassword);

        if (result.Succeeded)
        {
            // The password has been changed, so there is no forced-change requirement left
            user.MustChangePassword = false;
            user.PasswordChangedAt = DateTime.UtcNow;
            await _users.UpdateAsync(user);
        }

        return result.Succeeded
            ? IdentityResultInfo.Ok(user.Id)
            : IdentityResultInfo.Fail(result.Errors.Any(e => e.Code == "PasswordMismatch")
                ? "The current password is wrong."
                : string.Join(" | ", result.Errors.Select(e => e.Description)));
    }

    private async Task<AppUser?> FindUserAsync(string identifier, CancellationToken ct)
    {
        if (string.IsNullOrWhiteSpace(identifier)) return null;

        // Login is by email only - the phone is no longer a login identifier
        var value = identifier.Trim().ToLowerInvariant();
        if (!value.Contains('@')) return null;

        return await _users.FindByEmailAsync(value);
    }

    private async Task<AuthIdentity> ToAuthIdentityAsync(AppUser user)
    {
        var roles = await _users.GetRolesAsync(user);
        return new AuthIdentity(
            user.Id,
            user.Email ?? string.Empty,
            user.PhoneNumber ?? string.Empty,
            user.FullName,
            user.IsPhoneVerified,
            roles.ToList(),
            user.MustChangePassword,
            user.EmailConfirmed);
    }
}
