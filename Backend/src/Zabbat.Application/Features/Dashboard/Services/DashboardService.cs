using Microsoft.Extensions.Options;
using Zabbat.Application.Configuration;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Application.Features.Dashboard.DTOs;
using Zabbat.Application.Features.Dashboard.Interfaces;
using Zabbat.Application.Features.Requests.Interfaces;
using Zabbat.Application.Features.Requests.Models;
using Zabbat.Application.Features.Trades.Interfaces;
using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Dashboard.Services;

public class DashboardService : IDashboardService
{
    private readonly IServiceRequestRepository _requests;
    private readonly ICustomerRepository _customers;
    private readonly IRatingRepository _ratings;
    private readonly ITradeRepository _trades;
    private readonly AppOptions _options;

    public DashboardService(
        IServiceRequestRepository requests,
        ICustomerRepository customers,
        IRatingRepository ratings,
        ITradeRepository trades,
        IOptions<AppOptions> options)
    {
        _requests = requests;
        _customers = customers;
        _ratings = ratings;
        _trades = trades;
        _options = options.Value;
    }

    public async Task<DashboardSummaryDto> GetSummaryAsync(DateTime? from, DateTime? to, CancellationToken ct = default)
    {
        var now = DateTime.UtcNow;
        var rangeTo = to ?? now;
        var rangeFrom = from ?? rangeTo.Date.AddDays(-6);

        if (rangeFrom > rangeTo)
            throw new ValidationAppException("تاريخ البداية بعد تاريخ النهاية.");

        if ((rangeTo - rangeFrom).TotalDays > 366)
            throw new ValidationAppException("أطول فترة تحليل سنة واحدة.");

        var dayStart = StartOfTodayUtc();

        var today = await _requests.GetTotalsAsync(dayStart, now, ct);
        var range = await _requests.GetTotalsAsync(rangeFrom, rangeTo, ct);
        var statusCounts = await _requests.GetStatusCountsAsync(rangeFrom, rangeTo, ct);
        var series = await _requests.GetDailySeriesAsync(rangeFrom, rangeTo, ct);
        var average = await _ratings.GetAverageAsync(rangeFrom, rangeTo, ct);
        var newCustomers = await _customers.CountAsync(rangeFrom, ct);

        var trades = await _trades.ListAsync(false, ct);
        var activeTrades = trades.Where(t => t.IsActive).OrderBy(t => t.SortOrder).ToList();

        // One query for all trades instead of two queries per trade (this was the N+1)
        var topByTrade = await _requests.GetTopTechniciansByTradeAsync(
            activeTrades.Select(t => t.Id).ToList(), rangeFrom, rangeTo, 5, ct);

        var topTechnicians = activeTrades.Select(trade => new TradeTopTechniciansDto(
            trade.Id,
            trade.Name,
            topByTrade
                .Where(i => i.TradeId == trade.Id)
                .Select(i => new TopTechnicianDto(
                    i.TechnicianId,
                    i.FullName,
                    i.CompletedJobs,
                    i.Collected,
                    i.RatingAverage,
                    i.RatingsCount))
                .ToList())).ToList();

        var byDate = series.ToDictionary(p => p.Date);
        var filled = new List<DailySeriesPointDto>();
        for (var day = DateOnly.FromDateTime(rangeFrom.Date); day <= DateOnly.FromDateTime(rangeTo.Date); day = day.AddDays(1))
        {
            var point = byDate.TryGetValue(day, out var found) ? found : null;
            filled.Add(new DailySeriesPointDto(day, point?.Requests ?? 0, point?.Completed ?? 0));
        }

        return new DashboardSummaryDto(
            rangeFrom,
            rangeTo,
            new DashboardTotalsDto(today.Requests, today.Completed, today.Revenue, today.RefusedVisitFees, today.TotalCollected, today.Cancelled),
            new DashboardTotalsDto(range.Requests, range.Completed, range.Revenue, range.RefusedVisitFees, range.TotalCollected, range.Cancelled),
            statusCounts.Select(s => new StatusCountDto((int)s.Status, s.Status.ToDisplayName(), s.Count)).ToList(),
            filled,
            topTechnicians,
            average.Average,
            average.Count,
            newCustomers);
    }

    /// <summary>The start of today in Egypt time (or the time zone in the settings), converted to UTC.</summary>
    private DateTime StartOfTodayUtc()
    {
        var timeZone = ResolveTimeZone(_options.TimeZone);
        var localNow = TimeZoneInfo.ConvertTimeFromUtc(DateTime.UtcNow, timeZone);
        var localStart = DateTime.SpecifyKind(localNow.Date, DateTimeKind.Unspecified);
        return TimeZoneInfo.ConvertTimeToUtc(localStart, timeZone);
    }

    private static TimeZoneInfo ResolveTimeZone(string id)
    {
        try
        {
            return TimeZoneInfo.FindSystemTimeZoneById(id);
        }
        catch
        {
            return TimeZoneInfo.Utc;
        }
    }
}
