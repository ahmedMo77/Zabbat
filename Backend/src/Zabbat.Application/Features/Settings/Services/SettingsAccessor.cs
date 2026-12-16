using Zabbat.Application.Abstractions.Persistence;
using Zabbat.Application.Features.Settings.Interfaces;
using Zabbat.Domain.Entities;
using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Settings.Services;

public class SettingsAccessor : ISettingsAccessor
{
    private readonly ISettingsRepository _settings;
    private readonly IUnitOfWork _unitOfWork;

    public SettingsAccessor(ISettingsRepository settings, IUnitOfWork unitOfWork)
    {
        _settings = settings;
        _unitOfWork = unitOfWork;
    }

    public async Task<AppSetting> GetOrCreateAsync(CancellationToken ct = default)
    {
        var settings = await _settings.GetAsync(ct);
        if (settings is not null) return settings;

        settings = new AppSetting
        {
            VisitFeeAmount = 100m,
            VisitFeeMode = VisitFeeMode.AddedOnTop,
            VisitFeeNote = "رسوم الزيارة والكشف بتتحدد من الإدارة.",
            Currency = "EGP"
        };

        await _settings.AddAsync(settings, ct);
        await _unitOfWork.SaveChangesAsync(ct);
        return settings;
    }
}
