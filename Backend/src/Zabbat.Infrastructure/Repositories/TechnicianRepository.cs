using Microsoft.EntityFrameworkCore;
using Zabbat.Application.Features.Auth.Interfaces;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Application.Features.Requests.Interfaces;
using Zabbat.Application.Features.Settings.Interfaces;
using Zabbat.Application.Features.Technicians.Interfaces;
using Zabbat.Application.Features.Trades.Interfaces;
using Zabbat.Application.Configuration;
using Zabbat.Application.Features.Dashboard.Models;
using Zabbat.Application.Features.Requests.Models;
using Zabbat.Application.Features.Technicians.Models;
using Zabbat.Domain.Entities;
using Zabbat.Domain.Enums;
using Zabbat.Infrastructure.Persistence;

namespace Zabbat.Infrastructure.Repositories;

public class TechnicianRepository : ITechnicianRepository
{
    private readonly AppDbContext _db;

    public TechnicianRepository(AppDbContext db) => _db = db;

    public Task<TechnicianProfile?> GetByIdAsync(Guid id, CancellationToken ct = default) =>
        _db.Technicians
            .Include(t => t.Trades).ThenInclude(tt => tt.Trade)
            .Include(t => t.Ratings)
            // Trades and Ratings are two collections, so we split them into separate queries instead of one multiplied JOIN
            .AsSplitQuery()
            .FirstOrDefaultAsync(t => t.Id == id, ct);

    public Task<TechnicianProfile?> GetByUserIdAsync(Guid userId, CancellationToken ct = default) =>
        _db.Technicians
            .Include(t => t.Trades).ThenInclude(tt => tt.Trade)
            .Include(t => t.Ratings)
            .AsSplitQuery()
            .FirstOrDefaultAsync(t => t.UserId == userId, ct);

    public async Task<List<TechnicianProfile>> ListAsync(string? search, Guid? tradeId, bool? isSuspended, CancellationToken ct = default)
    {
        return await ApplyFilter(BaseQuery(), search, tradeId, isSuspended)
            .OrderBy(t => t.FullName)
            .ToListAsync(ct);
    }

    /// <summary>A single page from the database instead of every technician.</summary>
    public async Task<List<TechnicianProfile>> ListPagedAsync(string? search, Guid? tradeId, bool? isSuspended, int skip, int take, CancellationToken ct = default)
    {
        return await ApplyFilter(BaseQuery(), search, tradeId, isSuspended)
            .OrderBy(t => t.FullName)
            .Skip(skip < 0 ? 0 : skip)
            .Take(take <= 0 ? 20 : take)
            .ToListAsync(ct);
    }

    public Task<int> CountFilteredAsync(string? search, Guid? tradeId, bool? isSuspended, CancellationToken ct = default) =>
        ApplyFilter(_db.Technicians.AsNoTracking().AsQueryable(), search, tradeId, isSuspended).CountAsync(ct);

    private IQueryable<TechnicianProfile> BaseQuery() => _db.Technicians
        .AsNoTracking()
        .Include(t => t.Trades).ThenInclude(tt => tt.Trade)
        .Include(t => t.Ratings)
        .AsSplitQuery()
        .AsQueryable();

    private static IQueryable<TechnicianProfile> ApplyFilter(
        IQueryable<TechnicianProfile> query, string? search, Guid? tradeId, bool? isSuspended)
    {
        if (!string.IsNullOrWhiteSpace(search))
        {
            var term = search.Trim();
            query = query.Where(t => t.FullName.Contains(term) || t.Phone.Contains(term) || t.Email.Contains(term));
        }

        if (tradeId.HasValue)
            query = query.Where(t => t.Trades.Any(tt => tt.TradeId == tradeId.Value));

        if (isSuspended.HasValue)
            query = query.Where(t => t.IsSuspended == isSuspended.Value);

        return query;
    }

    public async Task<TechnicianStats> GetStatsAsync(Guid technicianId, CancellationToken ct = default)
    {
        var requests = await _db.ServiceRequests.AsNoTracking()
            .Where(r => r.TechnicianProfileId == technicianId)
            .Select(r => new { r.Status, r.TotalAmount, r.CollectedAmount, r.ConfirmedAmount, r.FinalAmount })
            .ToListAsync(ct);

        var ratings = await _db.Ratings.AsNoTracking()
            .Where(r => r.TechnicianProfileId == technicianId)
            .Select(r => r.Stars)
            .ToListAsync(ct);

        var completed = requests.Where(r => r.Status is RequestStatus.Completed or RequestStatus.Closed
            or RequestStatus.ResolvedByAdmin).ToList();

        var active = requests.Count(r => r.Status is RequestStatus.Assigned or RequestStatus.OnTheWay
            or RequestStatus.Arrived or RequestStatus.InProgress or RequestStatus.QuotePending
            or RequestStatus.QuoteAccepted or RequestStatus.AwaitingApproval
            or RequestStatus.AwaitingCustomerConfirmation or RequestStatus.PriceDisputed);

        var byStatus = requests
            .GroupBy(r => r.Status)
            .Select(g => new StatusCountItem(g.Key, g.Count()))
            .OrderBy(s => (int)s.Status)
            .ToList();

        return new TechnicianStats(
            requests.Count,
            completed.Count,
            active,
            completed.Sum(r => r.FinalAmount ?? r.ConfirmedAmount ?? r.CollectedAmount ?? r.TotalAmount ?? 0m),
            ratings.Count == 0 ? 0 : Math.Round(ratings.Average(s => (double)s), 1),
            ratings.Count,
            byStatus);
    }

    public async Task AddAsync(TechnicianProfile profile, CancellationToken ct = default) =>
        await _db.Technicians.AddAsync(profile, ct);

    public void Update(TechnicianProfile entity)
    {
        // The entity comes from a tracked query, so we only mark the root as modified.
        var entry = _db.Entry(entity);
        if (entry.State == EntityState.Detached) _db.Technicians.Attach(entity);
        entry.State = EntityState.Modified;
    }
}
