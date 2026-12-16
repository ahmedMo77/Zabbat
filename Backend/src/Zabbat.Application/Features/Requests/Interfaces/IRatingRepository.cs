using Zabbat.Domain.Entities;

namespace Zabbat.Application.Features.Requests.Interfaces;

public interface IRatingRepository
{
    Task<List<Rating>> GetRecentForTechnicianAsync(Guid technicianId, int take, CancellationToken ct = default);
    Task<(double Average, int Count)> GetAverageAsync(DateTime? from, DateTime? to, CancellationToken ct = default);
    Task AddAsync(Rating rating, CancellationToken ct = default);

    /// <summary>Has this request been rated before? (this prevents a duplicate confirmation)</summary>
    Task<bool> ExistsForRequestAsync(Guid serviceRequestId, CancellationToken ct = default);
}
