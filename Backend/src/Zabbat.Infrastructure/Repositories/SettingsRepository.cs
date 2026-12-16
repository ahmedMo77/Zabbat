using Microsoft.EntityFrameworkCore;
using Zabbat.Application.Features.Auth.Interfaces;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Application.Features.Requests.Interfaces;
using Zabbat.Application.Features.Settings.Interfaces;
using Zabbat.Application.Features.Technicians.Interfaces;
using Zabbat.Application.Features.Trades.Interfaces;
using Zabbat.Domain.Entities;
using Zabbat.Infrastructure.Persistence;

namespace Zabbat.Infrastructure.Repositories;

public class SettingsRepository : ISettingsRepository
{
    private readonly AppDbContext _db;

    public SettingsRepository(AppDbContext db) => _db = db;

    public Task<AppSetting?> GetAsync(CancellationToken ct = default) =>
        _db.Settings.FirstOrDefaultAsync(s => s.Id == AppSetting.SingletonId, ct);

    public async Task AddAsync(AppSetting settings, CancellationToken ct = default) =>
        await _db.Settings.AddAsync(settings, ct);

    public Task<List<TradeVisitFee>> ListTradeFeesAsync(CancellationToken ct = default) =>
        _db.TradeVisitFees.AsNoTracking().ToListAsync(ct);

    public async Task ReplaceTradeFeesAsync(IReadOnlyCollection<TradeVisitFee> fees, CancellationToken ct = default)
    {
        var existing = await _db.TradeVisitFees.ToListAsync(ct);
        _db.TradeVisitFees.RemoveRange(existing);
        await _db.TradeVisitFees.AddRangeAsync(fees, ct);
    }

    public void Update(AppSetting entity)
    {
        // The entity comes from a tracked query, so we only mark the root as modified.
        var entry = _db.Entry(entity);
        if (entry.State == EntityState.Detached) _db.Settings.Attach(entity);
        entry.State = EntityState.Modified;
    }
}
