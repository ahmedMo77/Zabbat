using Zabbat.Application.Features.Settings.DTOs;

namespace Zabbat.Application.Features.Settings.Interfaces;

public interface ISettingsManagementService
{
    Task<AdminSettingsDto> UpdateAsync(UpdateSettingsRequest request, CancellationToken ct = default);

    Task<VisitFeeSettingsDto> GetVisitFeeAsync(CancellationToken ct = default);
    Task<VisitFeeSettingsDto> UpdateVisitFeeAsync(UpdateVisitFeeSettingsRequest request, CancellationToken ct = default);
}
