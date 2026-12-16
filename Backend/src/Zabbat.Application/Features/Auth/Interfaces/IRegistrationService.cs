using Zabbat.Application.Features.Auth.DTOs;

namespace Zabbat.Application.Features.Auth.Interfaces;

/// <summary>
/// Register a new customer: the account is created unconfirmed, a code goes to the email, and the token comes
/// only after that code is confirmed.
/// </summary>
public interface IRegistrationService
{
    /// <summary>Creates the account (or refreshes an unconfirmed one) and sends the code.</summary>
    Task<RegisterChallengeResponse> RegisterAsync(RegisterRequest request, CancellationToken ct = default);

    /// <summary>Accepts the code and returns the session.</summary>
    Task<AuthResponse> ConfirmAsync(ConfirmRegistrationRequest request, CancellationToken ct = default);

    /// <summary>Sends a new code. The answer is the same whether or not the account exists.</summary>
    Task<RegisterChallengeResponse> ResendAsync(ResendRegistrationRequest request, CancellationToken ct = default);
}
