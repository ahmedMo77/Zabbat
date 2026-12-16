using Zabbat.Domain.Entities;

namespace Zabbat.Application.Features.Settings.Interfaces;

public interface ISettingsRepository
{
    Task<AppSetting?> GetAsync(CancellationToken ct = default);
    Task AddAsync(AppSetting settings, CancellationToken ct = default);
    void Update(AppSetting settings);

    Task<List<TradeVisitFee>> ListTradeFeesAsync(CancellationToken ct = default);
    Task ReplaceTradeFeesAsync(IReadOnlyCollection<TradeVisitFee> fees, CancellationToken ct = default);
}
