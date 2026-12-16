using Zabbat.Application.Features.Trades.DTOs;

namespace Zabbat.Application.Features.Technicians.DTOs;

public record CreateTechnicianRequest(
    string FullName,
    string Email,
    string Phone,
    string? NationalId,
    List<Guid> TradeIds);

public record CreateTechnicianResponse(TechnicianDto Technician, string GeneratedPassword);

public record TechnicianDto(
    Guid Id,
    Guid UserId,
    string FullName,
    string Email,
    string Phone,
    string? NationalId,
    bool IsSuspended,
    string? SuspensionReason,
    bool IsAvailable,
    double RatingAverage,
    int RatingsCount,
    IReadOnlyList<TradeBriefDto> Trades,
    DateTime CreatedAt);

public record SuspendTechnicianRequest(string? Reason);

public record SetAvailabilityRequest(bool IsAvailable);

public record TechnicianSummaryDto(
    Guid TechnicianId,
    string FullName,
    int TotalJobs,
    int CompletedJobs,
    int ActiveJobs,
    decimal TotalCollected,
    double RatingAverage,
    int RatingsCount,
    IReadOnlyList<RatingItemDto> RecentRatings,
    IReadOnlyList<StatusCountItemDto> JobsByStatus);

public record RatingItemDto(
    Guid RequestId,
    string RequestNumber,
    int Stars,
    string? Comment,
    string CustomerName,
    DateTime CreatedAt);

public record StatusCountItemDto(int Status, string Label, int Count);
