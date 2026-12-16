namespace Zabbat.Application.Features.Dashboard.Models;

/// <summary>
/// Dashboard figures: revenue from closed-out requests, the visit fees collected on refused quotes,
/// and the total of the two. The total is computed here in one place so the UI does not do the arithmetic itself.
/// </summary>
public record DashboardTotals(
    int Requests,
    int Completed,
    decimal Revenue,
    decimal RefusedVisitFees,
    decimal TotalCollected,
    int Cancelled);

public record DailyPoint(DateOnly Date, int Requests, int Completed);

public record TopTechnician(
    Guid TechnicianId,
    string FullName,
    int CompletedJobs,
    decimal Collected,
    double RatingAverage,
    int RatingsCount);

/// <summary>The same data as TopTechnician but tied to a trade, so the dashboard can fetch it in one query.</summary>
public record TopTechnicianByTrade(
    Guid TradeId,
    Guid TechnicianId,
    string FullName,
    int CompletedJobs,
    decimal Collected,
    double RatingAverage,
    int RatingsCount);
