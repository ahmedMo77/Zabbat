using System.Data.Common;
using System.Data;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Storage;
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

public class ServiceRequestRepository : IServiceRequestRepository
{
    private readonly AppDbContext _db;

    public ServiceRequestRepository(AppDbContext db) => _db = db;

    public Task<ServiceRequest?> GetByIdAsync(Guid id, CancellationToken ct = default) =>
        _db.ServiceRequests
            .Include(r => r.History)
            .FirstOrDefaultAsync(r => r.Id == id, ct);

    public Task<ServiceRequest?> GetByIdWithDetailsAsync(Guid id, CancellationToken ct = default) =>
        _db.ServiceRequests
            .Include(r => r.Trade)
            .Include(r => r.Customer).ThenInclude(c => c!.Phones)
            .Include(r => r.Photos)
            .Include(r => r.History)
            .Include(r => r.Rating)
            .Include(r => r.Technician).ThenInclude(t => t!.Trades).ThenInclude(tt => tt.Trade)
            .Include(r => r.Technician).ThenInclude(t => t!.Ratings)
            // More than one collection in the same query means multiplied JOINs (cartesian). Split into separate queries.
            .AsSplitQuery()
            .FirstOrDefaultAsync(r => r.Id == id, ct);

    public async Task<List<ServiceRequest>> ListForCustomerAsync(Guid customerProfileId, RequestStatus? status, CancellationToken ct = default)
    {
        var query = _db.ServiceRequests
            .AsNoTracking()
            .Include(r => r.Trade)
            .Include(r => r.Technician)
            .Where(r => r.CustomerProfileId == customerProfileId);

        if (status.HasValue) query = query.Where(r => r.Status == status.Value);

        return await query.OrderByDescending(r => r.CreatedAt).ToListAsync(ct);
    }

    public async Task<List<ServiceRequest>> ListForTechnicianAsync(Guid technicianId, RequestStatus? status, CancellationToken ct = default)
    {
        var query = _db.ServiceRequests
            .AsNoTracking()
            .Include(r => r.Trade)
            .Include(r => r.Customer).ThenInclude(c => c!.Phones)
            .Where(r => r.TechnicianProfileId == technicianId);

        if (status.HasValue) query = query.Where(r => r.Status == status.Value);

        return await query.OrderByDescending(r => r.CreatedAt).ToListAsync(ct);
    }

    /// <summary>A page of the customer's requests instead of all of them.</summary>
    public async Task<List<ServiceRequest>> ListForCustomerPagedAsync(Guid customerProfileId, RequestStatus? status, int skip, int take, CancellationToken ct = default)
    {
        var query = _db.ServiceRequests
            .AsNoTracking()
            .Include(r => r.Trade)
            .Include(r => r.Technician)
            .Where(r => r.CustomerProfileId == customerProfileId);

        if (status.HasValue) query = query.Where(r => r.Status == status.Value);

        return await query.OrderByDescending(r => r.CreatedAt)
            .Skip(skip < 0 ? 0 : skip)
            .Take(take <= 0 ? 20 : take)
            .ToListAsync(ct);
    }

    public Task<int> CountForCustomerWithStatusAsync(Guid customerProfileId, RequestStatus? status, CancellationToken ct = default)
    {
        var query = _db.ServiceRequests.AsNoTracking().Where(r => r.CustomerProfileId == customerProfileId);
        if (status.HasValue) query = query.Where(r => r.Status == status.Value);
        return query.CountAsync(ct);
    }

    /// <summary>A page of the technician's jobs instead of all of them.</summary>
    public async Task<List<ServiceRequest>> ListForTechnicianPagedAsync(Guid technicianId, RequestStatus? status, int skip, int take, CancellationToken ct = default)
    {
        var query = _db.ServiceRequests
            .AsNoTracking()
            .Include(r => r.Trade)
            .Include(r => r.Customer).ThenInclude(c => c!.Phones)
            .Where(r => r.TechnicianProfileId == technicianId);

        if (status.HasValue) query = query.Where(r => r.Status == status.Value);

        return await query.OrderByDescending(r => r.CreatedAt)
            .Skip(skip < 0 ? 0 : skip)
            .Take(take <= 0 ? 20 : take)
            .ToListAsync(ct);
    }

    public Task<int> CountForTechnicianAsync(Guid technicianId, RequestStatus? status, CancellationToken ct = default)
    {
        var query = _db.ServiceRequests.AsNoTracking().Where(r => r.TechnicianProfileId == technicianId);
        if (status.HasValue) query = query.Where(r => r.Status == status.Value);
        return query.CountAsync(ct);
    }

    public async Task<List<ServiceRequest>> ListForAdminAsync(AdminRequestFilter filter, CancellationToken ct = default)
    {
        var skip = filter.Skip < 0 ? 0 : filter.Skip;
        var take = filter.Take <= 0 ? 50 : Math.Min(filter.Take, 200);

        return await ApplyAdminFilter(_db.ServiceRequests
                .AsNoTracking()
                .Include(r => r.Trade)
                .Include(r => r.Customer).ThenInclude(c => c!.Phones)
                .Include(r => r.Technician)
                .AsQueryable(), filter)
            .OrderByDescending(r => r.CreatedAt)
            .Skip(skip)
            .Take(take)
            .ToListAsync(ct);
    }

    public Task<int> CountForAdminAsync(AdminRequestFilter filter, CancellationToken ct = default) =>
        ApplyAdminFilter(_db.ServiceRequests.AsNoTracking().AsQueryable(), filter).CountAsync(ct);

    private static IQueryable<ServiceRequest> ApplyAdminFilter(IQueryable<ServiceRequest> query, AdminRequestFilter filter)
    {
        if (filter.Statuses is { Count: > 0 })
            query = query.Where(r => filter.Statuses.Contains(r.Status));
        else if (filter.Status.HasValue)
            query = query.Where(r => r.Status == filter.Status.Value);

        if (filter.TradeId.HasValue) query = query.Where(r => r.TradeId == filter.TradeId.Value);
        if (filter.TechnicianId.HasValue) query = query.Where(r => r.TechnicianProfileId == filter.TechnicianId.Value);
        if (filter.From.HasValue) query = query.Where(r => r.CreatedAt >= filter.From.Value);
        if (filter.To.HasValue) query = query.Where(r => r.CreatedAt <= filter.To.Value);

        if (!string.IsNullOrWhiteSpace(filter.Search))
        {
            var term = filter.Search.Trim();
            query = query.Where(r =>
                r.RequestNumber.Contains(term) ||
                r.Description.Contains(term) ||
                r.AddressDetails.Contains(term) ||
                r.ContactPhone.Contains(term) ||
                (r.Customer != null && (r.Customer.FullName.Contains(term) ||
                                        r.Customer.Phones.Any(p => p.Phone.Contains(term)))));
        }

        return query;
    }

    public async Task<List<StatusCount>> GetStatusCountsAsync(DateTime? from, DateTime? to, CancellationToken ct = default)
    {
        var query = _db.ServiceRequests.AsNoTracking().AsQueryable();
        if (from.HasValue) query = query.Where(r => r.CreatedAt >= from.Value);
        if (to.HasValue) query = query.Where(r => r.CreatedAt <= to.Value);

        // Aggregation in the database, not in memory: the table grows and pulling every row just to count them makes no sense
        var rows = await query
            .GroupBy(r => r.Status)
            .Select(g => new { Status = g.Key, Count = g.Count() })
            .ToListAsync(ct);

        return rows
            .OrderBy(r => (int)r.Status)
            .Select(r => new StatusCount(r.Status, r.Count))
            .ToList();
    }

    public async Task<DashboardTotals> GetTotalsAsync(DateTime? from, DateTime? to, CancellationToken ct = default)
    {
        var query = _db.ServiceRequests.AsNoTracking().AsQueryable();
        if (from.HasValue) query = query.Where(r => r.CreatedAt >= from.Value);
        if (to.HasValue) query = query.Where(r => r.CreatedAt <= to.Value);

        // The numbers are computed in the database (COUNT and SUM); we do not load all the rows into memory
        var rows = await query
            .GroupBy(r => 1)
            .Select(g => new
            {
                Requests = g.Count(),
                Completed = g.Count(r => r.Status == RequestStatus.Completed ||
                                         r.Status == RequestStatus.Closed ||
                                         r.Status == RequestStatus.ResolvedByAdmin),
                // SQLite cannot sum decimals, so we sum double in the database and cast to decimal afterwards.
                // These numbers are for display on the dashboard, and Postgres (production) sums numeric exactly anyway.
                Revenue = g.Sum(r => (r.Status == RequestStatus.Completed ||
                                      r.Status == RequestStatus.Closed ||
                                      r.Status == RequestStatus.ResolvedByAdmin)
                    ? (double)(r.FinalAmount ?? r.ConfirmedAmount ?? r.CollectedAmount ?? r.TotalAmount ?? 0m)
                    : 0d),
                // The visit fee collected on requests closed by a refused quote (or a refused repair).
                // It is not part of Revenue above, so nothing is counted twice.
                RefusedVisitFees = g.Sum(r => (r.Status == RequestStatus.Refused ||
                                               r.Status == RequestStatus.QuoteRefused)
                    ? (double)r.VisitFeeAmount
                    : 0d),
                Cancelled = g.Count(r => r.Status == RequestStatus.Cancelled)
            })
            .ToListAsync(ct);

        // ToList + FirstOrDefault instead of FirstOrDefault directly: the aggregate query returns a single row,
        // and EF warns that a First without OrderBy is not guaranteed to be deterministic.
        var totals = rows.FirstOrDefault();

        return totals is null
            ? new DashboardTotals(0, 0, 0m, 0m, 0m, 0)
            : new DashboardTotals(
                totals.Requests,
                totals.Completed,
                (decimal)totals.Revenue,
                (decimal)totals.RefusedVisitFees,
                (decimal)totals.Revenue + (decimal)totals.RefusedVisitFees,
                totals.Cancelled);
    }

    public async Task<List<DailyPoint>> GetDailySeriesAsync(DateTime from, DateTime to, CancellationToken ct = default)
    {
        var rows = await _db.ServiceRequests.AsNoTracking()
            .Where(r => r.CreatedAt >= from && r.CreatedAt <= to)
            .Select(r => new { r.CreatedAt, r.CompletedAt, r.ConfirmedAt, r.CollectedAt, r.Status })
            .ToListAsync(ct);

        var points = new Dictionary<DateOnly, DailyPoint>();

        foreach (var row in rows)
        {
            var day = DateOnly.FromDateTime(row.CreatedAt.Date);
            var existing = points.TryGetValue(day, out var found) ? found : new DailyPoint(day, 0, 0);
            points[day] = new DailyPoint(day, existing.Requests + 1, existing.Completed);
        }

        // A finished row lands on the chart on the day it finished. Old rows carry CompletedAt; if one is missing we
        // fall back to the confirmation and then the collection time, so finished work is never left off the chart.
        foreach (var row in rows.Where(r => IsClosedOut(r.Status)))
        {
            var finishedAt = row.CompletedAt ?? row.ConfirmedAt ?? row.CollectedAt;
            if (finishedAt is null) continue;

            var day = DateOnly.FromDateTime(finishedAt.Value.Date);
            var existing = points.TryGetValue(day, out var found) ? found : new DailyPoint(day, 0, 0);
            points[day] = new DailyPoint(day, existing.Requests, existing.Completed + 1);
        }

        return points.Values.OrderBy(p => p.Date).ToList();
    }

    /// <summary>
    /// The top technicians for every trade in two queries only (not two queries per trade): one groups the work per (trade, technician),
    /// and one fetches the technician names and their ratings. Before this the dashboard ran two queries per trade.
    /// </summary>
    public async Task<List<TopTechnicianByTrade>> GetTopTechniciansByTradeAsync(
        IReadOnlyCollection<Guid> tradeIds, DateTime? from, DateTime? to, int takePerTrade, CancellationToken ct = default)
    {
        if (tradeIds.Count == 0) return new List<TopTechnicianByTrade>();

        var query = _db.ServiceRequests.AsNoTracking()
            .Where(r => tradeIds.Contains(r.TradeId) && r.TechnicianProfileId != null &&
                        (r.Status == RequestStatus.Completed || r.Status == RequestStatus.Closed ||
                         r.Status == RequestStatus.ResolvedByAdmin));

        if (from.HasValue) query = query.Where(r => r.CompletedAt >= from.Value);
        if (to.HasValue) query = query.Where(r => r.CompletedAt <= to.Value);

        var grouped = await query
            .GroupBy(r => new { r.TradeId, TechnicianId = r.TechnicianProfileId!.Value })
            .Select(g => new
            {
                g.Key.TradeId,
                g.Key.TechnicianId,
                Jobs = g.Count(),
                Collected = g.Sum(r => (double)(r.FinalAmount ?? r.ConfirmedAmount ?? r.CollectedAmount ?? r.TotalAmount ?? 0m))
            })
            .ToListAsync(ct);

        var take = takePerTrade <= 0 ? 5 : takePerTrade;

        var top = grouped
            .GroupBy(x => x.TradeId)
            .SelectMany(g => g.OrderByDescending(x => x.Jobs).ThenByDescending(x => x.Collected).Take(take))
            .ToList();

        if (top.Count == 0) return new List<TopTechnicianByTrade>();

        var ids = top.Select(t => t.TechnicianId).Distinct().ToList();

        var technicians = await _db.Technicians.AsNoTracking()
            .Where(t => ids.Contains(t.Id))
            .Select(t => new
            {
                t.Id,
                t.FullName,
                RatingsCount = t.Ratings.Count,
                Stars = t.Ratings.Sum(r => r.Stars)
            })
            .ToListAsync(ct);

        var byId = technicians.ToDictionary(t => t.Id);

        return top.Select(t =>
        {
            byId.TryGetValue(t.TechnicianId, out var tech);
            var count = tech?.RatingsCount ?? 0;
            var average = count == 0 ? 0 : Math.Round((double)(tech!.Stars) / count, 1);

            return new TopTechnicianByTrade(
                t.TradeId,
                t.TechnicianId,
                tech?.FullName ?? string.Empty,
                t.Jobs,
                (decimal)t.Collected,
                average,
                count);
        }).ToList();
    }

    public async Task<int> CountForCustomerAsync(Guid customerProfileId, CancellationToken ct = default) =>
        await _db.ServiceRequests.AsNoTracking().CountAsync(r => r.CustomerProfileId == customerProfileId, ct);

    public async Task<string> NextRequestNumberAsync(CancellationToken ct = default)
    {
        // The day part keeps the server's local date, the same as the numbers already stored.
        var day = DateTime.Now.ToString("yyyyMMdd");
        var prefix = "ZB-" + day + "-";

        // A database that predates the counter can already hold numbers for today, so the first row starts above them.
        var usedToday = await _db.ServiceRequests
            .AsNoTracking()
            .Where(r => r.RequestNumber.StartsWith(prefix))
            .Select(r => r.RequestNumber)
            .ToListAsync(ct);

        var highest = 0;

        foreach (var number in usedToday)
        {
            if (number.Length > prefix.Length &&
                int.TryParse(number[prefix.Length..], out var parsed) &&
                parsed > highest)
            {
                highest = parsed;
            }
        }

        var next = await IncrementCounterAsync(day, highest + 1, ct);

        return prefix + next.ToString("0000");
    }

    /// <summary>
    /// Takes the next number of the day in a single statement: insert the row, or increment it when it exists.
    /// The database performs the increment, so two requests created at the same moment cannot receive the same number.
    /// </summary>
    private async Task<int> IncrementCounterAsync(string day, int firstNumber, CancellationToken ct)
    {
        var connection = _db.Database.GetDbConnection();
        var openedHere = connection.State != ConnectionState.Open;

        if (openedHere)
        {
            await connection.OpenAsync(ct);
        }

        try
        {
            await using var command = connection.CreateCommand();

            command.Transaction = _db.Database.CurrentTransaction?.GetDbTransaction();
            command.CommandText =
                """
                INSERT INTO "RequestNumberCounters" ("Day", "LastNumber")
                VALUES (@day, @first)
                ON CONFLICT ("Day") DO UPDATE SET "LastNumber" = "RequestNumberCounters"."LastNumber" + 1
                RETURNING "LastNumber"
                """;

            var dayParameter = command.CreateParameter();
            dayParameter.ParameterName = "@day";
            dayParameter.Value = day;
            command.Parameters.Add(dayParameter);

            var firstParameter = command.CreateParameter();
            firstParameter.ParameterName = "@first";
            firstParameter.Value = firstNumber;
            command.Parameters.Add(firstParameter);

            var result = await command.ExecuteScalarAsync(ct);

            return Convert.ToInt32(result);
        }
        finally
        {
            if (openedHere)
            {
                await connection.CloseAsync();
            }
        }
    }

    public async Task AddAsync(ServiceRequest request, CancellationToken ct = default) =>
        await _db.ServiceRequests.AddAsync(request, ct);

    public async Task AddHistoryAsync(RequestStatusHistory history, CancellationToken ct = default) =>
        await _db.RequestStatusHistories.AddAsync(history, ct);

    public void Update(ServiceRequest entity)
    {
        // The entity comes from a tracked query, so we only mark the root as modified.
        var entry = _db.Entry(entity);
        if (entry.State == EntityState.Detached) _db.ServiceRequests.Attach(entity);
        entry.State = EntityState.Modified;
    }

    /// <summary>The request is finished: closed by customer confirmation, resolved by admin, or the legacy Completed state.</summary>
    private static bool IsClosedOut(RequestStatus status) => status is
        RequestStatus.Completed or RequestStatus.Closed or RequestStatus.ResolvedByAdmin;

}
