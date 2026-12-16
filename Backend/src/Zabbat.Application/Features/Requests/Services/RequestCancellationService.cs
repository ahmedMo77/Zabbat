using Zabbat.Application.Abstractions.Persistence;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Application.Features.Requests.DTOs;
using Zabbat.Application.Features.Requests.Interfaces;
using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Requests.Services;

public class RequestCancellationService : IRequestCancellationService
{
    private readonly ICustomerContext _customerContext;
    private readonly IServiceRequestRepository _requests;
    private readonly IRequestStatusService _statusService;
    private readonly IRequestDtoFactory _dtoFactory;
    private readonly IUnitOfWork _unitOfWork;

    public RequestCancellationService(
        ICustomerContext customerContext,
        IServiceRequestRepository requests,
        IRequestStatusService statusService,
        IRequestDtoFactory dtoFactory,
        IUnitOfWork unitOfWork)
    {
        _customerContext = customerContext;
        _requests = requests;
        _statusService = statusService;
        _dtoFactory = dtoFactory;
        _unitOfWork = unitOfWork;
    }

    public async Task<RequestDetailsDto> CancelAsync(Guid id, CancelRequestRequest request, CancellationToken ct = default)
    {
        var customer = await _customerContext.RequireCurrentAsync(ct);
        var entity = await _requests.GetByIdAsync(id, ct) ?? throw new NotFoundAppException("الطلب مش موجود.");

        if (entity.CustomerProfileId != customer.Id)
            throw new ForbiddenAppException("الطلب ده مش بتاعك.");

        if (entity.Status is not (RequestStatus.Pending or RequestStatus.Assigned))
            throw new ValidationAppException("مش ممكن تلغي الطلب بعد ما الفني اتحرك. كلم الدعم.");

        entity.CancellationReason = request.Reason?.Trim();
        entity.ClosedAt = DateTime.UtcNow;
        await _statusService.ChangeAsync(entity, RequestStatus.Cancelled, "The customer cancelled the request", ct);

        _requests.Update(entity);
        await _unitOfWork.SaveChangesAsync(ct);

        var saved = await _requests.GetByIdWithDetailsAsync(id, ct) ?? entity;
        return await _dtoFactory.CreateDetailsAsync(saved, ct);
    }
}
