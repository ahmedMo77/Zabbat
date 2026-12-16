using Zabbat.Application.Abstractions.Persistence;
using Zabbat.Application.Common.Models;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Requests.DTOs;
using Zabbat.Application.Features.Requests.Interfaces;
using Zabbat.Application.Features.Settings.Interfaces;
using Zabbat.Application.Features.Technicians.Interfaces;
using Zabbat.Application.Support;
using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Requests.Services;

/// <summary>
/// The technician's steps on a job: on the way, arrived, quote, started, finished with the collected amount, or recorded a customer refusal.
/// Every transition is validated here on the server, and no profit or commission field is ever returned to the technician.
/// </summary>
public class TechnicianJobService : ITechnicianJobService
{
    private readonly ITechnicianContext _technicianContext;
    private readonly IServiceRequestRepository _requests;
    private readonly IRequestAccessGuard _accessGuard;
    private readonly IRequestStatusService _statusService;
    private readonly IRequestDtoFactory _dtoFactory;
    private readonly IUnitOfWork _unitOfWork;

    public TechnicianJobService(
        ITechnicianContext technicianContext,
        IServiceRequestRepository requests,
        IRequestAccessGuard accessGuard,
        IRequestStatusService statusService,
        IRequestDtoFactory dtoFactory,
        IUnitOfWork unitOfWork)
    {
        _technicianContext = technicianContext;
        _requests = requests;
        _accessGuard = accessGuard;
        _statusService = statusService;
        _dtoFactory = dtoFactory;
        _unitOfWork = unitOfWork;
    }

    public async Task<IReadOnlyList<RequestSummaryDto>> ListMyJobsAsync(RequestStatus? status, CancellationToken ct = default)
    {
        var technician = await _technicianContext.RequireCurrentAsync(ct);
        var list = await _requests.ListForTechnicianAsync(technician.Id, status, ct);
        return list.Select(_dtoFactory.CreateSummary).ToList();
    }

    public async Task<PageDto<RequestSummaryDto>> ListMyJobsPagedAsync(RequestStatus? status, int page, int pageSize, CancellationToken ct = default)
    {
        var technician = await _technicianContext.RequireCurrentAsync(ct);

        var safePageSize = pageSize <= 0 ? 20 : Math.Min(pageSize, 200);
        var safePage = page <= 0 ? 1 : page;
        var skip = (safePage - 1) * safePageSize;

        var list = await _requests.ListForTechnicianPagedAsync(technician.Id, status, skip, safePageSize, ct);
        var total = await _requests.CountForTechnicianAsync(technician.Id, status, ct);

        return PageDto<RequestSummaryDto>.Create(
            list.Select(_dtoFactory.CreateSummary).ToList(), total, safePage, safePageSize);
    }

    public async Task<RequestDetailsDto> MarkOnTheWayAsync(Guid id, CancellationToken ct = default)
    {
        var entity = await _accessGuard.RequireAssignedJobAsync(id, ct);
        EnsureStatus(entity, RequestStatus.Assigned, "You cannot mark yourself as on the way in this state.");

        entity.OnTheWayAt = DateTime.UtcNow;
        await _statusService.ChangeAsync(entity, RequestStatus.OnTheWay, "The technician is on the way to the customer", ct);

        return await SaveAsync(entity, ct);
    }

    public async Task<RequestDetailsDto> MarkArrivedAsync(Guid id, CancellationToken ct = default)
    {
        var entity = await _accessGuard.RequireAssignedJobAsync(id, ct);
        EnsureStatus(entity, RequestStatus.OnTheWay, "You cannot record arrival before marking yourself as on the way.");

        entity.ArrivedAt = DateTime.UtcNow;
        await _statusService.ChangeAsync(entity, RequestStatus.Arrived, "The technician arrived at the customer", ct);

        return await SaveAsync(entity, ct);
    }

    public async Task<RequestDetailsDto> StartWorkAsync(Guid id, CancellationToken ct = default)
    {
        var entity = await _accessGuard.RequireAssignedJobAsync(id, ct);

        // Pressing start twice is harmless: answer 200 with the same state.
        if (entity.Status == RequestStatus.InProgress) return await SaveAsync(entity, ct);

        // The price is agreed verbally on site, so the repair starts right after the arrival. QuoteAccepted is
        // tolerated only for requests that were created before the quote step was removed.
        if (entity.Status is not (RequestStatus.Arrived or RequestStatus.QuoteAccepted))
            throw new ValidationAppException("مش ممكن تبدأ التصليح قبل ما تسجّل وصولك.");

        entity.StartedAt ??= DateTime.UtcNow;
        await _statusService.ChangeAsync(entity, RequestStatus.InProgress, "The customer agreed and the technician started the repair", ct);

        return await SaveAsync(entity, ct);
    }

    // The quote step was removed: the price is agreed verbally with the customer on site. There is no endpoint that
    // records a quote, and no request can enter QuotePending or QuoteAccepted any more. Those statuses stay in the
    // enum only so requests created before the change still read correctly, and they are tolerated as inputs below.

    public async Task<RequestDetailsDto> CompleteAsync(Guid id, CompleteJobRequest request, CancellationToken ct = default)
    {
        var entity = await _accessGuard.RequireAssignedJobAsync(id, ct);

        if (request.CollectedAmount.HasValue && request.TotalAmount.HasValue &&
            request.CollectedAmount.Value != request.TotalAmount.Value)
            throw new ValidationAppException("المبلغين مختلفين. ابعت collectedAmount بس (أو totalAmount القديم لوحده).");

        var raw = request.CollectedAmount ?? request.TotalAmount
                  ?? throw new ValidationAppException("اكتب المبلغ اللي حصّلته من العميل.");

        var amount = Money.Require(raw, "المبلغ المحصّل");

        // Repeat for the same request: the same amount returns 200 with the same state, a different amount returns 409.
        var alreadySubmitted = entity.CollectedAmount
                               ?? (IsAfterCollection(entity.Status) ? entity.TotalAmount : null);

        if (alreadySubmitted.HasValue)
        {
            if (alreadySubmitted.Value == amount) return await SaveAsync(entity, ct);
            throw new ConflictAppException("الطلب ده فيه مبلغ مختلف مسجّل بالفعل، ومش ممكن تغيّره من ناحيتك.");
        }

        // The amount is recorded once, on site, after the price was agreed verbally: from the arrival, from the repair
        // in progress, or (for requests created before the change) from an accepted quote.
        if (entity.Status is not (RequestStatus.Arrived or RequestStatus.InProgress or RequestStatus.QuoteAccepted))
            throw new ConflictAppException("مش ممكن تدخل المبلغ في الحالة دي.");

        var now = DateTime.UtcNow;
        entity.CollectedAmount = amount;
        entity.TotalAmount = amount; // A copy for older clients, to be removed in a future release
        entity.CollectedAt = now;
        entity.PriceSubmittedAt = now;
        if (!string.IsNullOrWhiteSpace(request.Note)) entity.TechnicianNote = request.Note.Trim();

        await _statusService.ChangeAsync(entity, RequestStatus.AwaitingCustomerConfirmation,
            "The technician recorded the collected amount and is waiting for the customer's confirmation", ct);

        return await SaveAsync(entity, ct);
    }

    public async Task<RequestDetailsDto> RefuseAsync(Guid id, RefuseJobRequest request, CancellationToken ct = default)
    {
        var entity = await _accessGuard.RequireAssignedJobAsync(id, ct);

        if (entity.Status is not (RequestStatus.Arrived or RequestStatus.InProgress or RequestStatus.QuoteAccepted))
            throw new ConflictAppException("مش ممكن تسجّل رفض العميل في الحالة دي.");

        if (string.IsNullOrWhiteSpace(request.Reason))
            throw new ValidationAppException("اكتب سبب رفض العميل.");

        // The request stops here at the visit fee the customer was shown when he created it. We deliberately do
        // not re-read the admin setting, so changing the fee later never changes an existing request.

        // What the technician actually took for the visit. Left out means nothing was recorded.
        if (request.CollectedFee.HasValue)
        {
            var collected = Money.Require(request.CollectedFee.Value, "رسوم الزيارة المحصّلة");
            if (collected > entity.VisitFeeAmount)
                throw new ValidationAppException(
                    $"رسوم الزيارة على الطلب ده {entity.VisitFeeAmount:0.##}، ومش ممكن تسجّل أكتر من كده.");

            entity.VisitFeeCollectedAmount = collected;
            entity.VisitFeeCollectedAt = DateTime.UtcNow;
        }

        entity.RefusalReason = request.Reason.Trim();
        entity.ClosedAt = DateTime.UtcNow;
        await _statusService.ChangeAsync(entity, RequestStatus.Refused, "The customer refused the repair; the technician collected the visit fee", ct);

        return await SaveAsync(entity, ct);
    }

    /// <summary>The states that mean the technician has already recorded an amount (including the legacy ones).</summary>
    private static bool IsAfterCollection(RequestStatus status) => status is
        RequestStatus.AwaitingApproval or RequestStatus.AwaitingCustomerConfirmation or
        RequestStatus.PriceDisputed or RequestStatus.Closed or RequestStatus.Completed or
        RequestStatus.ResolvedByAdmin;

    private async Task<RequestDetailsDto> SaveAsync(Zabbat.Domain.Entities.ServiceRequest entity, CancellationToken ct)
    {
        _requests.Update(entity);
        await _unitOfWork.SaveChangesAsync(ct);

        var saved = await _requests.GetByIdWithDetailsAsync(entity.Id, ct) ?? entity;
        return await _dtoFactory.CreateDetailsAsync(saved, ct);
    }

    private static void EnsureStatus(Zabbat.Domain.Entities.ServiceRequest entity, RequestStatus expected, string message)
    {
        if (entity.Status != expected) throw new ValidationAppException(message);
    }
}
