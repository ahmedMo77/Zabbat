using Zabbat.Application.Features.Auth.DTOs;

namespace Zabbat.Application.Features.Auth.Interfaces;

/// <summary>Builds a full session (token + user data) from an Identity user.</summary>
public interface IAuthSessionFactory
{
    Task<AuthResponse> CreateAsync(AuthIdentity identity, CancellationToken ct = default);
}
