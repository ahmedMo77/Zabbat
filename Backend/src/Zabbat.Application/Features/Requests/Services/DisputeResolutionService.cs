using Zabbat.Application.Abstractions.Persistence;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Requests.DTOs;
using Zabbat.Application.Features.Requests.Interfaces;
using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Requests.Services;

/// <summary>Resolving the customer's objection to the amount: send it back to the technician, close at the amount, or close as a refusal.</summary>
public class DisputeResolutionService : IDisputeResolutionService
{
    private readonly IServiceRequestRepository _requests;
    private readonly IRequestStatusService _statusService;
    private readonly IRequestDtoFactory _dtoFactory;
    private readonly IUnitOfWork _unitOfWork;

    public DisputeResolutionService(
        IServiceRequestRepository requests,
        IRequestStatusService statusService,
        IRequestDtoFactory dtoFactory,
        IUnitOfWork unitOfWork)
    {
        _requests = requests;
        _statusService = statusService;
        _dtoFactory = dtoFactory;
        _unitOfWork = unitOfWork;
    }

    public async Task<RequestDetailsDto> ResolveAsync(Guid id, ResolveDisputeRequest request, CancellationToken ct = default)
    {
        var entity = await _requests.GetByIdAsync(id, ct) ?? throw new NotFoundAppException("الطلب مش موجود.");

        if (entity.Status != RequestStatus.PriceDisputed)
            throw new ValidationAppException("الطلب مش في حالة خلاف على المبلغ.");

        switch ((request.Action ?? string.Empty).Trim().ToLowerInvariant())
        {
            case "reopen":
                entity.TotalAmount = null;
                entity.CollectedAmount = null;
                entity.CollectedAt = null;
                entity.ConfirmedAmount = null;
                entity.ConfirmedAt = null;
                entity.ConflictReason = null;
                entity.ConflictDelta = null;
                entity.PriceSubmittedAt = null;
                entity.DisputeReason = null;
                await _statusService.ChangeAsync(entity, RequestStatus.InProgress,
                    request.Note?.Trim() ?? "The admin sent the request back to the technician to correct the amount", ct);
                break;

            case "complete":
                var amount = request.TotalAmount ?? entity.TotalAmount;
                if (amount is null || amount <= 0)
                    throw new ValidationAppException("اكتب المبلغ النهائي اللي اتفقتوا عليه.");
                entity.TotalAmount = amount;
                entity.CollectedAmount ??= amount;
                entity.CompletedAt = DateTime.UtcNow;
                entity.ClosedAt = DateTime.UtcNow;
                await _statusService.ChangeAsync(entity, RequestStatus.Completed,
                    request.Note?.Trim() ?? "The admin resolved the dispute and confirmed the amount", ct);
                break;

            case "refuse":
                entity.ClosedAt = DateTime.UtcNow;
                entity.RefusalReason ??= "The admin closed the request after the amount dispute";
                await _statusService.ChangeAsync(entity, RequestStatus.Refused,
                    request.Note?.Trim() ?? "The admin closed the request as refused", ct);
                break;

            default:
                throw new ValidationAppException("الإجراء لازم يكون reopen أو complete أو refuse.");
        }

        _requests.Update(entity);
        await _unitOfWork.SaveChangesAsync(ct);

        var saved = await _requests.GetByIdWithDetailsAsync(entity.Id, ct) ?? entity;
        return await _dtoFactory.CreateDetailsAsync(saved, ct);
    }
}
