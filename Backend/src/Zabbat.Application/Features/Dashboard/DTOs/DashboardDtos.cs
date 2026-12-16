namespace Zabbat.Application.Features.Dashboard.DTOs;

/// <summary>
/// revenue = revenue from closed-out requests (as before, unchanged).
/// refusedVisitFees = the visit fee collected on refused quotes, on its own line.
/// totalCollected = revenue + refusedVisitFees, computed on the server.
/// </summary>
public record DashboardTotalsDto(
    int Requests,
    int Completed,
    decimal Revenue,
    decimal RefusedVisitFees,
    decimal TotalCollected,
    int Cancelled);

public record StatusCountDto(int Status, string Label, int Count);

public record DailySeriesPointDto(DateOnly Date, int Requests, int Completed);

public record TopTechnicianDto(
    Guid TechnicianId,
    string FullName,
    int CompletedJobs,
    decimal Collected,
    double RatingAverage,
    int RatingsCount);

public record TradeTopTechniciansDto(Guid TradeId, string TradeName, IReadOnlyList<TopTechnicianDto> Technicians);

public record DashboardSummaryDto(
    DateTime From,
    DateTime To,
    DashboardTotalsDto Today,
    DashboardTotalsDto Range,
    IReadOnlyList<StatusCountDto> StatusCounts,
    IReadOnlyList<DailySeriesPointDto> RequestsSeries,
    IReadOnlyList<TradeTopTechniciansDto> TopTechnicians,
    double AverageRating,
    int RatingsCount,
    int NewCustomers);
