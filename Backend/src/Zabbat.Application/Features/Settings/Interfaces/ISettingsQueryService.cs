using Zabbat.Application.Features.Settings.DTOs;

namespace Zabbat.Application.Features.Settings.Interfaces;

public interface ISettingsQueryService
{
    Task<PublicSettingsDto> GetPublicAsync(CancellationToken ct = default);
    Task<AdminSettingsDto> GetAdminAsync(CancellationToken ct = default);
}
