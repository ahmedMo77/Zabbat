using Zabbat.Application.Abstractions.Persistence;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Requests.DTOs;
using Zabbat.Application.Features.Requests.Interfaces;
using Zabbat.Application.Features.Technicians.Interfaces;
using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Requests.Services;

public class RequestAssignmentService : IRequestAssignmentService
{
    private readonly IServiceRequestRepository _requests;
    private readonly ITechnicianRepository _technicians;
    private readonly IRequestStatusService _statusService;
    private readonly IRequestDtoFactory _dtoFactory;
    private readonly IUnitOfWork _unitOfWork;

    public RequestAssignmentService(
        IServiceRequestRepository requests,
        ITechnicianRepository technicians,
        IRequestStatusService statusService,
        IRequestDtoFactory dtoFactory,
        IUnitOfWork unitOfWork)
    {
        _requests = requests;
        _technicians = technicians;
        _statusService = statusService;
        _dtoFactory = dtoFactory;
        _unitOfWork = unitOfWork;
    }

    public async Task<RequestDetailsDto> AssignAsync(Guid id, AssignRequestRequest request, CancellationToken ct = default)
    {
        var entity = await _requests.GetByIdAsync(id, ct) ?? throw new NotFoundAppException("الطلب مش موجود.");

        if (entity.Status is not (RequestStatus.Pending or RequestStatus.Assigned))
            throw new ValidationAppException("مش ممكن تعيّن فني للطلب في حالته الحالية.");

        var technician = await _technicians.GetByIdAsync(request.TechnicianId, ct)
                         ?? throw new NotFoundAppException("الفني مش موجود.");

        if (technician.IsSuspended)
            throw new ValidationAppException("الفني ده موقوف. اختار فني تاني.");

        if (technician.Trades.All(t => t.TradeId != entity.TradeId))
            throw new ValidationAppException("الفني ده مش مسجل في الصنعة دي.");

        entity.TechnicianProfileId = technician.Id;
        entity.AssignedAt = DateTime.UtcNow;
        await _statusService.ChangeAsync(entity, RequestStatus.Assigned,
            request.Note?.Trim() ?? "Technician assigned: " + technician.FullName, ct);

        _requests.Update(entity);
        await _unitOfWork.SaveChangesAsync(ct);

        var saved = await _requests.GetByIdWithDetailsAsync(id, ct) ?? entity;
        return await _dtoFactory.CreateDetailsAsync(saved, ct);
    }
}
