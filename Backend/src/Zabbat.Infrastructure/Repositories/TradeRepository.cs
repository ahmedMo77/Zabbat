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

public class TradeRepository : ITradeRepository
{
    private readonly AppDbContext _db;

    public TradeRepository(AppDbContext db) => _db = db;

    public async Task<List<Trade>> ListAsync(bool onlyActive, CancellationToken ct = default)
    {
        var query = _db.Trades.AsNoTracking().Include(t => t.Technicians).AsQueryable();
        if (onlyActive) query = query.Where(t => t.IsActive);
        return await query.OrderBy(t => t.SortOrder).ThenBy(t => t.Name).ToListAsync(ct);
    }

    public Task<Trade?> GetByIdAsync(Guid id, CancellationToken ct = default) =>
        _db.Trades.Include(t => t.Technicians).FirstOrDefaultAsync(t => t.Id == id, ct);

    public Task<bool> NameExistsAsync(string name, Guid? excludeId = null, CancellationToken ct = default) =>
        _db.Trades.AnyAsync(t => t.Name == name && (excludeId == null || t.Id != excludeId), ct);

    public async Task AddAsync(Trade trade, CancellationToken ct = default) =>
        await _db.Trades.AddAsync(trade, ct);

    public void Update(Trade entity)
    {
        // The entity comes from a tracked query, so we only mark the root as modified.
        var entry = _db.Entry(entity);
        if (entry.State == EntityState.Detached) _db.Trades.Attach(entity);
        entry.State = EntityState.Modified;
    }
}
