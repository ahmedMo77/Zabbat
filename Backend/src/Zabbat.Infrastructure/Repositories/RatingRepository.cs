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

public class RatingRepository : IRatingRepository
{
    private readonly AppDbContext _db;

    public RatingRepository(AppDbContext db) => _db = db;

    public async Task<List<Rating>> GetRecentForTechnicianAsync(Guid technicianId, int take, CancellationToken ct = default) =>
        await _db.Ratings
            .AsNoTracking()
            .Include(r => r.ServiceRequest)
            .Include(r => r.Customer)
            .Where(r => r.TechnicianProfileId == technicianId)
            .OrderByDescending(r => r.CreatedAt)
            .Take(take)
            .ToListAsync(ct);

    public async Task<(double Average, int Count)> GetAverageAsync(DateTime? from, DateTime? to, CancellationToken ct = default)
    {
        var query = _db.Ratings.AsNoTracking().AsQueryable();
        if (from.HasValue) query = query.Where(r => r.CreatedAt >= from.Value);
        if (to.HasValue) query = query.Where(r => r.CreatedAt <= to.Value);

        var stars = await query.Select(r => r.Stars).ToListAsync(ct);
        return stars.Count == 0
            ? (0, 0)
            : (Math.Round(stars.Average(s => (double)s), 1), stars.Count);
    }

    public Task<bool> ExistsForRequestAsync(Guid serviceRequestId, CancellationToken ct = default) =>
        _db.Ratings.AsNoTracking().AnyAsync(r => r.ServiceRequestId == serviceRequestId, ct);

    public async Task AddAsync(Rating rating, CancellationToken ct = default) =>
        await _db.Ratings.AddAsync(rating, ct);
}
