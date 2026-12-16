using Zabbat.Application.Features.Auth.DTOs;

namespace Zabbat.Application.Features.Auth.Interfaces;

/// <summary>Turns an Identity user into display data, while checking for a suspended/blocked/unconfirmed account.</summary>
public interface IAuthUserResolver
{
    Task<UserInfoDto> ResolveAsync(AuthIdentity identity, CancellationToken ct = default);
}
