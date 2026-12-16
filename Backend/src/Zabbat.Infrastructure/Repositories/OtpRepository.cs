using Microsoft.EntityFrameworkCore;
using Zabbat.Application.Features.Auth.Interfaces;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Application.Features.Requests.Interfaces;
using Zabbat.Application.Features.Settings.Interfaces;
using Zabbat.Application.Features.Technicians.Interfaces;
using Zabbat.Application.Features.Trades.Interfaces;
using Zabbat.Domain.Entities;
using Zabbat.Domain.Enums;
using Zabbat.Infrastructure.Persistence;

namespace Zabbat.Infrastructure.Repositories;

public class OtpRepository : IOtpRepository
{
    private readonly AppDbContext _db;

    public OtpRepository(AppDbContext db) => _db = db;

    public async Task AddAsync(OtpCode code, CancellationToken ct = default) =>
        await _db.OtpCodes.AddAsync(code, ct);

    public Task<OtpCode?> GetLatestActiveAsync(Guid userId, OtpPurpose purpose, CancellationToken ct = default)
    {
        var now = DateTime.UtcNow;
        return _db.OtpCodes
            .Where(o => o.UserId == userId && o.Purpose == purpose && o.ConsumedAt == null && o.ExpiresAt > now)
            .OrderByDescending(o => o.CreatedAt)
            .FirstOrDefaultAsync(ct);
    }

    public void Update(OtpCode entity)
    {
        // The entity comes from a tracked query, so we only mark the root as modified.
        var entry = _db.Entry(entity);
        if (entry.State == EntityState.Detached) _db.OtpCodes.Attach(entity);
        entry.State = EntityState.Modified;
    }
}
