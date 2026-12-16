using Zabbat.Domain.Entities;
using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Auth.Interfaces;

public interface IOtpRepository
{
    Task AddAsync(OtpCode code, CancellationToken ct = default);
    Task<OtpCode?> GetLatestActiveAsync(Guid userId, OtpPurpose purpose, CancellationToken ct = default);
    void Update(OtpCode code);
}
