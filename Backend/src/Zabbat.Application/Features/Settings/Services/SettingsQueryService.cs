using Zabbat.Application.Features.Settings.DTOs;
using Zabbat.Application.Features.Settings.Interfaces;
using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Settings.Services;

public class SettingsQueryService : ISettingsQueryService
{
    private readonly ISettingsAccessor _accessor;

    public SettingsQueryService(ISettingsAccessor accessor) => _accessor = accessor;

    public async Task<PublicSettingsDto> GetPublicAsync(CancellationToken ct = default)
    {
        var settings = await _accessor.GetOrCreateAsync(ct);

        return new PublicSettingsDto(
            settings.VisitFeeAmount,
            settings.VisitFeeMode,
            settings.VisitFeeMode.ToDisplayName(),
            // The customer app shows this sentence inside an Arabic screen, so it is built in Arabic here
            VisitFeeNoteText.ForCustomer(settings.VisitFeeNote, settings.VisitFeeAmount, settings.VisitFeeMode, settings.Currency),
            settings.Currency);
    }

    public async Task<AdminSettingsDto> GetAdminAsync(CancellationToken ct = default)
    {
        var settings = await _accessor.GetOrCreateAsync(ct);

        return new AdminSettingsDto(
            settings.VisitFeeAmount,
            settings.VisitFeeMode,
            settings.VisitFeeMode.ToDisplayName(),
            settings.VisitFeeNote,
            settings.Currency,
            settings.UpdatedAt);
    }
}
