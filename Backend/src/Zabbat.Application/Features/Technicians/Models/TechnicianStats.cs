using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Technicians.Models;

public record TechnicianStats(
    int TotalJobs,
    int CompletedJobs,
    int ActiveJobs,
    decimal TotalCollected,
    double RatingAverage,
    int RatingsCount,
    IReadOnlyList<StatusCountItem> JobsByStatus);

public record StatusCountItem(RequestStatus Status, int Count);
