using Zabbat.Application.Abstractions.Persistence;
using Zabbat.Application.Abstractions.Security;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Requests.DTOs;
using Zabbat.Application.Features.Requests.Interfaces;
using Zabbat.Application.Support;
using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Requests.Services;

/// <summary>
/// The admin's resolution of an amount dispute: upheld (the technician's amount stands) or adjusted (a corrected amount).
/// The decision is recorded under the admin who made it, and the request moves to ResolvedByAdmin.
/// </summary>
public class AdminReconciliationService : IAdminReconciliationService
{
    public const string Upheld = "upheld";
    public const string Adjusted = "adjusted";

    private readonly IServiceRequestRepository _requests;
    private readonly IRequestStatusService _statusService;
    private readonly IRequestDtoFactory _dtoFactory;
    private readonly ICurrentUser _currentUser;
    private readonly IUnitOfWork _unitOfWork;

    public AdminReconciliationService(
        IServiceRequestRepository requests,
        IRequestStatusService statusService,
        IRequestDtoFactory dtoFactory,
        ICurrentUser currentUser,
        IUnitOfWork unitOfWork)
    {
        _requests = requests;
        _statusService = statusService;
        _dtoFactory = dtoFactory;
        _currentUser = currentUser;
        _unitOfWork = unitOfWork;
    }

    public async Task<RequestDetailsDto> ResolveAsync(Guid id, ResolveConflictRequest request, CancellationToken ct = default)
    {
        var entity = await _requests.GetByIdAsync(id, ct) ?? throw new NotFoundAppException("الطلب مش موجود.");

        var resolution = (request.Resolution ?? string.Empty).Trim().ToLowerInvariant();
        if (resolution is not (Upheld or Adjusted))
            throw new ValidationAppException("resolution لازم يكون upheld أو adjusted.");

        if (string.IsNullOrWhiteSpace(request.Note))
            throw new ValidationAppException("اكتب سبب القرار، لأنه بيتسجل في سجل الطلب.");

        decimal finalAmount;

        if (resolution == Adjusted)
        {
            if (request.FinalAmount is null)
                throw new ValidationAppException("اخترت تعديل المبلغ، اكتب المبلغ النهائي.");

            finalAmount = Money.Require(request.FinalAmount.Value, "المبلغ النهائي");
        }
        else
        {
            finalAmount = entity.CollectedAmount ?? entity.TotalAmount
                          ?? throw new ConflictAppException("مفيش مبلغ محصّل على الطلب ده عشان يتأيد.");
        }

        // Repeat of the same decision: 200. A different decision after resolution: 409.
        if (entity.Status == RequestStatus.ResolvedByAdmin)
        {
            if (entity.Resolution == resolution && entity.FinalAmount == finalAmount)
                return await SaveAsync(entity, ct);

            throw new ConflictAppException("الطلب ده اتحل بقرار مختلف بالفعل.");
        }

        if (entity.Status != RequestStatus.PriceDisputed)
            throw new ConflictAppException("الطلب مش في حالة خلاف على المبلغ.");

        var now = DateTime.UtcNow;
        entity.Resolution = resolution;
        entity.FinalAmount = finalAmount;
        entity.ResolvedAt = now;
        entity.ResolvedByUserId = _currentUser.UserId;
        entity.CompletedAt ??= now;

        await _statusService.ChangeAsync(entity, RequestStatus.ResolvedByAdmin, request.Note.Trim(), ct);

        return await SaveAsync(entity, ct);
    }

    private async Task<RequestDetailsDto> SaveAsync(Zabbat.Domain.Entities.ServiceRequest entity, CancellationToken ct)
    {
        _requests.Update(entity);
        await _unitOfWork.SaveChangesAsync(ct);

        var saved = await _requests.GetByIdWithDetailsAsync(entity.Id, ct) ?? entity;
        return await _dtoFactory.CreateDetailsAsync(saved, ct);
    }
}
