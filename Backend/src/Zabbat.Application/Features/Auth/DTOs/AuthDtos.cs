namespace Zabbat.Application.Features.Auth.DTOs;

/// <summary>Register a new customer with email, password and name. A code is sent to the email before the account works.</summary>
public record RegisterRequest(string FullName, string Email, string Password);

/// <summary>
/// The answer to registering or to asking for a new code: no token yet.
/// requiresEmailVerification tells the app to open the "enter the code" screen.
/// </summary>
public record RegisterChallengeResponse(bool RequiresEmailVerification, int ExpiresInMinutes);

/// <summary>Confirm the code that was sent to the email at registration.</summary>
public record ConfirmRegistrationRequest(string Email, string Code);

/// <summary>Ask for a new registration code.</summary>
public record ResendRegistrationRequest(string Email);

public record LoginRequest(string Email, string Password);

/// <summary>
/// mustChangePassword = true means the account must change its password first:
/// any other route returns 403 with the code password_change_required.
/// </summary>
public record AuthResponse(string AccessToken, DateTime ExpiresAt, UserInfoDto User, bool MustChangePassword = false);

public record UserInfoDto(Guid Id, string FullName, string Email, string? Phone, string Role, Guid? ProfileId);

/// <summary>Request a password reset code. It goes to the email.</summary>
public record PasswordResetRequestDto(string Email);

/// <summary>Confirm the code and set the new password.</summary>
public record PasswordResetConfirmRequest(string Email, string Code, string NewPassword);

/// <summary>Change the password while signed in (for customers and technicians).</summary>
public record ChangePasswordRequest(string CurrentPassword, string NewPassword);

public record MessageResponse(string Message);
