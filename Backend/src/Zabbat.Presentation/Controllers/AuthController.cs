using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using Zabbat.Application.Abstractions.Security;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Auth.DTOs;
using Zabbat.Application.Features.Auth.Interfaces;
using Zabbat.Application.Features.Customers.DTOs;

namespace Zabbat.Presentation.Controllers;

[ApiController]
[Route("api/auth")]
[EnableRateLimiting("auth")]
public class AuthController : ControllerBase
{
    private readonly IRegistrationService _registration;
    private readonly IAuthenticationService _authentication;
    private readonly IPasswordResetService _passwordReset;
    private readonly IPasswordChangeService _passwordChange;
    private readonly ILoginThrottle _loginThrottle;

    public AuthController(
        IRegistrationService registration,
        IAuthenticationService authentication,
        IPasswordResetService passwordReset,
        IPasswordChangeService passwordChange,
        ILoginThrottle loginThrottle)
    {
        _registration = registration;
        _authentication = authentication;
        _passwordReset = passwordReset;
        _passwordChange = passwordChange;
        _loginThrottle = loginThrottle;
    }

    /// <summary>Register a new customer. A code is sent to the email; no token comes back until it is confirmed.</summary>
    [HttpPost("register")]
    [AllowAnonymous]
    public async Task<ActionResult<RegisterChallengeResponse>> Register([FromBody] RegisterRequest request, CancellationToken ct) =>
        Ok(await _registration.RegisterAsync(request, ct));

    /// <summary>Confirm the code sent at registration and get the token.</summary>
    [HttpPost("register/confirm")]
    [AllowAnonymous]
    public async Task<ActionResult<AuthResponse>> ConfirmRegistration(
        [FromBody] ConfirmRegistrationRequest request, CancellationToken ct) =>
        Ok(await _registration.ConfirmAsync(request, ct));

    /// <summary>Send a new registration code. The answer is the same whether or not the account exists.</summary>
    [HttpPost("register/resend")]
    [AllowAnonymous]
    public async Task<ActionResult<RegisterChallengeResponse>> ResendRegistration(
        [FromBody] ResendRegistrationRequest request, CancellationToken ct) =>
        Ok(await _registration.ResendAsync(request, ct));

    /// <summary>Sign in with email and password.</summary>
    [HttpPost("login")]
    [AllowAnonymous]
    public async Task<ActionResult<AuthResponse>> Login([FromBody] LoginRequest request, CancellationToken ct)
    {
        var ip = HttpContext.Connection.RemoteIpAddress?.ToString() ?? "unknown";

        // Network-level protection: too many failed attempts from the same IP means a temporary block
        if (_loginThrottle.IsBlocked(ip))
            throw new TooManyRequestsAppException(
                "محاولات دخول غلط كتير من الشبكة دي. جرّب تاني بعد 15 دقيقة.",
                TooManyRequestsAppException.NetworkThrottled);

        try
        {
            var response = await _authentication.LoginAsync(request, ct);
            _loginThrottle.Reset(ip);
            return Ok(response);
        }
        catch (UnauthorizedAppException)
        {
            _loginThrottle.RecordFailure(ip);
            throw;
        }
    }

    /// <summary>Request a password reset code by email. Returns the same response if the email is not registered.</summary>
    [HttpPost("password-reset/request")]
    [AllowAnonymous]
    public async Task<ActionResult<OtpChallengeDto>> RequestPasswordReset(
        [FromBody] PasswordResetRequestDto request, CancellationToken ct) =>
        Ok(await _passwordReset.RequestAsync(request, ct));

    /// <summary>Confirm the reset code and set the new password.</summary>
    [HttpPost("password-reset/confirm")]
    [AllowAnonymous]
    public async Task<ActionResult<MessageResponse>> ConfirmPasswordReset(
        [FromBody] PasswordResetConfirmRequest request, CancellationToken ct) =>
        Ok(await _passwordReset.ConfirmAsync(request, ct));

    /// <summary>Change the password while signed in (customer or technician).</summary>
    [HttpPost("change-password")]
    [Authorize]
    public async Task<ActionResult<MessageResponse>> ChangePassword(
        [FromBody] ChangePasswordRequest request, CancellationToken ct) =>
        Ok(await _passwordChange.ChangeAsync(request, ct));

    /// <summary>The current user's data</summary>
    [HttpGet("me")]
    [Authorize]
    public async Task<ActionResult<UserInfoDto>> Me(CancellationToken ct) =>
        Ok(await _authentication.GetCurrentUserAsync(ct));
}
