using Zabbat.Application.Features.Requests.DTOs;
using Zabbat.Application.Features.Technicians.DTOs;
using Zabbat.Application.Features.Trades.Mappings;
using Zabbat.Domain.Entities;

namespace Zabbat.Application.Features.Technicians.Mappings;

public static class TechnicianMappings
{
    public static double RatingAverage(this IEnumerable<Rating> ratings)
    {
        var list = ratings as ICollection<Rating> ?? ratings.ToList();
        return list.Count == 0 ? 0 : Math.Round(list.Average(r => (double)r.Stars), 1);
    }

    public static TechnicianDto ToDto(this TechnicianProfile tech) => new(
        tech.Id,
        tech.UserId,
        tech.FullName,
        tech.Email,
        tech.Phone,
        tech.NationalId,
        tech.IsSuspended,
        tech.SuspensionReason,
        tech.IsAvailable,
        tech.Ratings.RatingAverage(),
        tech.Ratings.Count,
        tech.Trades.Where(t => t.Trade is not null).Select(t => t.Trade!.ToBriefDto()).ToList(),
        tech.CreatedAt);

    public static TechnicianCardDto ToCardDto(this TechnicianProfile tech) => new(
        tech.Id,
        tech.FullName,
        tech.Phone,
        tech.Ratings.RatingAverage(),
        tech.Ratings.Count,
        tech.Trades.Where(t => t.Trade is not null).Select(t => t.Trade!.Name).ToList(),
        tech.IsAvailable);
}
