using Microsoft.EntityFrameworkCore;
using Zabbat.Application.Features.Auth.Interfaces;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Application.Support;
using Zabbat.Application.Features.Requests.Interfaces;
using Zabbat.Application.Features.Settings.Interfaces;
using Zabbat.Application.Features.Technicians.Interfaces;
using Zabbat.Application.Features.Trades.Interfaces;
using Zabbat.Domain.Entities;
using Zabbat.Infrastructure.Persistence;

namespace Zabbat.Infrastructure.Repositories;

public class CustomerRepository : ICustomerRepository
{
    private readonly AppDbContext _db;

    public CustomerRepository(AppDbContext db) => _db = db;

    public Task<CustomerProfile?> GetByIdAsync(Guid id, CancellationToken ct = default) =>
        _db.Customers.Include(c => c.Phones).FirstOrDefaultAsync(c => c.Id == id, ct);

    public Task<CustomerProfile?> GetByUserIdAsync(Guid userId, CancellationToken ct = default) =>
        _db.Customers.Include(c => c.Phones).FirstOrDefaultAsync(c => c.UserId == userId, ct);

    public async Task<List<CustomerProfile>> ListAsync(string? search, bool? isBlocked, CancellationToken ct = default)
    {
        return await ApplyFilter(_db.Customers.AsNoTracking().Include(c => c.Phones).AsQueryable(), search, isBlocked)
            .OrderByDescending(c => c.CreatedAt)
            .ToListAsync(ct);
    }

    /// <summary>The same filtering but only one page from the database (Skip/Take) instead of fetching every customer.</summary>
    public async Task<List<CustomerProfile>> ListPagedAsync(string? search, bool? isBlocked, int skip, int take, CancellationToken ct = default)
    {
        return await ApplyFilter(_db.Customers.AsNoTracking().Include(c => c.Phones).AsQueryable(), search, isBlocked)
            .OrderByDescending(c => c.CreatedAt)
            .Skip(skip < 0 ? 0 : skip)
            .Take(take <= 0 ? 20 : take)
            .ToListAsync(ct);
    }

    public Task<int> CountFilteredAsync(string? search, bool? isBlocked, CancellationToken ct = default) =>
        ApplyFilter(_db.Customers.AsNoTracking().AsQueryable(), search, isBlocked).CountAsync(ct);

    private static IQueryable<CustomerProfile> ApplyFilter(IQueryable<CustomerProfile> query, string? search, bool? isBlocked)
    {
        if (!string.IsNullOrWhiteSpace(search))
        {
            var term = search.Trim();
            var normalized = PhoneNumber.Normalize(term);

            query = query.Where(c =>
                c.FullName.Contains(term) ||
                c.Email.Contains(term) ||
                c.Phones.Any(p => p.Phone.Contains(term) || p.Phone == normalized));
        }

        if (isBlocked.HasValue)
            query = query.Where(c => c.IsBlocked == isBlocked.Value);

        return query;
    }

    public Task<int> CountAsync(DateTime? from, CancellationToken ct = default)
    {
        var query = _db.Customers.AsNoTracking().AsQueryable();
        if (from.HasValue) query = query.Where(c => c.CreatedAt >= from.Value);
        return query.CountAsync(ct);
    }

    public async Task<Dictionary<Guid, int>> GetRequestCountsAsync(IReadOnlyCollection<Guid> customerIds, CancellationToken ct = default)
    {
        if (customerIds.Count == 0) return new Dictionary<Guid, int>();

        return await _db.ServiceRequests.AsNoTracking()
            .Where(r => customerIds.Contains(r.CustomerProfileId))
            .GroupBy(r => r.CustomerProfileId)
            .Select(g => new { CustomerId = g.Key, Count = g.Count() })
            .ToDictionaryAsync(x => x.CustomerId, x => x.Count, ct);
    }

    public async Task AddAsync(CustomerProfile profile, CancellationToken ct = default) =>
        await _db.Customers.AddAsync(profile, ct);

    public void Update(CustomerProfile entity)
    {
        // The entity comes from a tracked query, so we only mark the root as modified.
        var entry = _db.Entry(entity);
        if (entry.State == EntityState.Detached) _db.Customers.Attach(entity);
        entry.State = EntityState.Modified;
    }
}
