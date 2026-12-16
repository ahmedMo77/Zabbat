using Zabbat.Domain.Entities;

namespace Zabbat.Application.Features.Technicians.Interfaces;

/// <summary>Loads the technician profile of the current request's owner and confirms they are not suspended.</summary>
public interface ITechnicianContext
{
    Task<TechnicianProfile> RequireCurrentAsync(CancellationToken ct = default);
}
