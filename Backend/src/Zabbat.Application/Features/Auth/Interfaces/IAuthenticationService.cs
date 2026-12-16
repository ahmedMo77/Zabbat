using Zabbat.Application.Features.Auth.DTOs;

namespace Zabbat.Application.Features.Auth.Interfaces;

public interface IAuthenticationService
{
    Task<AuthResponse> LoginAsync(LoginRequest request, CancellationToken ct = default);
    Task<UserInfoDto> GetCurrentUserAsync(CancellationToken ct = default);
}
