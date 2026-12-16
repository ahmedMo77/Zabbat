using Zabbat.Domain.Entities;

namespace Zabbat.Application.Features.Settings.Interfaces;

/// <summary>Gets the settings row, and creates it with the default values if it does not exist.</summary>
public interface ISettingsAccessor
{
    Task<AppSetting> GetOrCreateAsync(CancellationToken ct = default);
}
