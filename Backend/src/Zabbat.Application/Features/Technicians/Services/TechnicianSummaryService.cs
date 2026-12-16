using Zabbat.Application.Features.Requests.Interfaces;
using Zabbat.Application.Features.Technicians.DTOs;
using Zabbat.Application.Features.Technicians.Interfaces;
using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Technicians.Services;

/// <summary>"My work summary" for the technician: their numbers and ratings, with no commission calculation.</summary>
public class TechnicianSummaryService : ITechnicianSummaryService
{
    private readonly ITechnicianContext _context;
    private readonly ITechnicianRepository _technicians;
    private readonly IRatingRepository _ratings;

    public TechnicianSummaryService(ITechnicianContext context, ITechnicianRepository technicians, IRatingRepository ratings)
    {
        _context = context;
        _technicians = technicians;
        _ratings = ratings;
    }

    public async Task<TechnicianSummaryDto> GetMySummaryAsync(CancellationToken ct = default)
    {
        var tech = await _context.RequireCurrentAsync(ct);
        var stats = await _technicians.GetStatsAsync(tech.Id, ct);
        var recent = await _ratings.GetRecentForTechnicianAsync(tech.Id, 10, ct);

        return new TechnicianSummaryDto(
            tech.Id,
            tech.FullName,
            stats.TotalJobs,
            stats.CompletedJobs,
            stats.ActiveJobs,
            stats.TotalCollected,
            stats.RatingAverage,
            stats.RatingsCount,
            recent.Select(r => new RatingItemDto(
                r.ServiceRequestId,
                r.ServiceRequest?.RequestNumber ?? string.Empty,
                r.Stars,
                r.Comment,
                r.Customer?.FullName ?? string.Empty,
                r.CreatedAt)).ToList(),
            stats.JobsByStatus.Select(s => new StatusCountItemDto(
                (int)s.Status,
                s.Status.ToDisplayName(),
                s.Count)).ToList());
    }
}
