using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.Tokens;
using Zabbat.Application.Abstractions.Persistence;
using Zabbat.Application.Abstractions.Security;
using Zabbat.Application.Features.Auth.Interfaces;
using Zabbat.Application.Configuration;
using Zabbat.Application.Features.Dashboard.Models;
using Zabbat.Application.Features.Requests.Models;
using Zabbat.Application.Features.Technicians.Models;

namespace Zabbat.Infrastructure.Identity;

public class JwtTokenService : ITokenService
{
    private readonly JwtOptions _options;

    public JwtTokenService(IOptions<JwtOptions> options) => _options = options.Value;

    public TokenResult GenerateToken(AuthIdentity user)
    {
        var key = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(_options.Key));
        var credentials = new SigningCredentials(key, SecurityAlgorithms.HmacSha256);
        var expiresAt = DateTime.UtcNow.AddDays(_options.ExpiryDays);

        var claims = new List<Claim>
        {
            new(JwtRegisteredClaimNames.Sub, user.Id.ToString()),
            new(ClaimTypes.NameIdentifier, user.Id.ToString()),
            new(ClaimTypes.Name, user.FullName),
            new(ClaimTypes.Email, user.Email),
            new("phone", user.Phone)
        };

        // The account has to change its password first: the middleware reads this claim and blocks the other routes
        if (user.MustChangePassword) claims.Add(new Claim("pwd_change", "1"));

        claims.AddRange(user.Roles.Select(role => new Claim(ClaimTypes.Role, role)));

        var token = new JwtSecurityToken(
            issuer: _options.Issuer,
            audience: _options.Audience,
            claims: claims,
            notBefore: DateTime.UtcNow,
            expires: expiresAt,
            signingCredentials: credentials);

        return new TokenResult(new JwtSecurityTokenHandler().WriteToken(token), expiresAt);
    }
}
