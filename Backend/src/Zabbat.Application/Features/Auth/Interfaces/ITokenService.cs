namespace Zabbat.Application.Features.Auth.Interfaces;

public record TokenResult(string AccessToken, DateTime ExpiresAt);

public interface ITokenService
{
    TokenResult GenerateToken(AuthIdentity user);
}
