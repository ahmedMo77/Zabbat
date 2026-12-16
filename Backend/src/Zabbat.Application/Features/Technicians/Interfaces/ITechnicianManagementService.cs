using Zabbat.Application.Features.Technicians.DTOs;

namespace Zabbat.Application.Features.Technicians.Interfaces;

public interface ITechnicianManagementService
{
    Task<CreateTechnicianResponse> CreateAsync(CreateTechnicianRequest request, CancellationToken ct = default);
    Task<TechnicianDto> SuspendAsync(Guid id, SuspendTechnicianRequest request, CancellationToken ct = default);
    Task<TechnicianDto> ActivateAsync(Guid id, CancellationToken ct = default);
    Task<TechnicianDto> SetAvailabilityAsync(SetAvailabilityRequest request, CancellationToken ct = default);
}
