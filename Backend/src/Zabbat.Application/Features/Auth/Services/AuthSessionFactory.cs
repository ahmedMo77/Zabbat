using Zabbat.Application.Features.Auth.DTOs;
using Zabbat.Application.Features.Auth.Interfaces;

namespace Zabbat.Application.Features.Auth.Services;

public class AuthSessionFactory : IAuthSessionFactory
{
    private readonly IAuthUserResolver _resolver;
    private readonly ITokenService _tokens;

    public AuthSessionFactory(IAuthUserResolver resolver, ITokenService tokens)
    {
        _resolver = resolver;
        _tokens = tokens;
    }

    public async Task<AuthResponse> CreateAsync(AuthIdentity identity, CancellationToken ct = default)
    {
        var user = await _resolver.ResolveAsync(identity, ct);
        var token = _tokens.GenerateToken(identity);
        return new AuthResponse(token.AccessToken, token.ExpiresAt, user, identity.MustChangePassword);
    }
}
