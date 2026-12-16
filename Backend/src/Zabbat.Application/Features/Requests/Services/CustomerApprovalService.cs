using Zabbat.Application.Abstractions.Persistence;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Application.Features.Requests.DTOs;
using Zabbat.Application.Features.Requests.Interfaces;
using Zabbat.Application.Features.Settings.Interfaces;
using Zabbat.Application.Support;
using Zabbat.Domain.Entities;
using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Requests.Services;

/// <summary>
/// The customer's reply to the quote, their confirmation of the amount the technician recorded, their objection, and the rating.
/// Comparing the amount the technician reported with the one the customer confirmed is what surfaces a mismatch, so it happens here on the server.
/// </summary>
public class CustomerApprovalService : ICustomerApprovalService
{
    /// <summary>The two amounts differ.</summary>
    public const string ReasonAmountMismatch = "amount_mismatch";

    /// <summary>The customer raised a verbal objection to the amount.</summary>
    public const string ReasonCustomerObjection = "customer_objection";

    private readonly ICustomerContext _customerContext;
    private readonly IServiceRequestRepository _requests;
    private readonly IRatingRepository _ratings;
    private readonly IRequestStatusService _statusService;
    private readonly IRequestDtoFactory _dtoFactory;
    private readonly IUnitOfWork _unitOfWork;

    public CustomerApprovalService(
        ICustomerContext customerContext,
        IServiceRequestRepository requests,
        IRatingRepository ratings,
        IRequestStatusService statusService,
        IRequestDtoFactory dtoFactory,
        IUnitOfWork unitOfWork)
    {
        _customerContext = customerContext;
        _requests = requests;
        _ratings = ratings;
        _statusService = statusService;
        _dtoFactory = dtoFactory;
        _unitOfWork = unitOfWork;
    }

    // The quote step was removed: the price is agreed verbally on site, so there is no endpoint that records a quote
    // and no endpoint that accepts or refuses one. RequestStatus.QuotePending / QuoteAccepted / QuoteRefused stay in
    // the enum only so requests created before the change still read correctly.

    public async Task<RequestDetailsDto> ConfirmAsync(Guid id, ConfirmAmountRequest request, CancellationToken ct = default)
    {
        var customer = await _customerContext.RequireCurrentAsync(ct);
        var entity = await LoadOwnedAsync(id, customer.Id, ct);

        if (request.Amount is null)
            throw new ValidationAppException("اكتب المبلغ اللي دفعته زي ما الفني سجّله.");

        var amount = Money.Require(request.Amount.Value, "المبلغ اللي بتأكده");

        var collected = entity.CollectedAmount ?? entity.TotalAmount
                        ?? throw new ConflictAppException("مفيش مبلغ من الفني مستني تأكيدك على الطلب ده.");

        // Repeat with the same amount: 200 with the same state. A different amount after closing or after a dispute: 409.
        if (entity.Status is RequestStatus.Closed or RequestStatus.ResolvedByAdmin or RequestStatus.Completed)
        {
            if (entity.ConfirmedAmount == amount) return await SaveAsync(entity, ct);
            throw new ConflictAppException("الطلب ده اتأكد بمبلغ مختلف بالفعل.");
        }

        if (entity.Status == RequestStatus.PriceDisputed && entity.ConflictReason == ReasonAmountMismatch)
        {
            if (entity.ConfirmedAmount == amount) return await SaveAsync(entity, ct);
            throw new ConflictAppException("فيه اعتراض مفتوح على المبلغ، والإدارة هي اللي بتحله.");
        }

        if (entity.Status is not (RequestStatus.AwaitingCustomerConfirmation or RequestStatus.AwaitingApproval))
            throw new ConflictAppException("مفيش مبلغ مستني تأكيدك في الحالة دي.");

        var now = DateTime.UtcNow;

        // Old requests that only recorded totalAmount: we complete the new snapshot from it.
        entity.CollectedAmount ??= collected;
        entity.ConfirmedAmount = amount;
        entity.ConfirmedAt = now;

        if (amount == collected)
        {
            entity.ClosedAt = now;
            entity.CompletedAt ??= now;
            entity.ConflictReason = null;
            entity.ConflictDelta = null;

            await _statusService.ChangeAsync(entity, RequestStatus.Closed,
                "The customer confirmed the same amount the technician recorded; the request was closed", ct);
        }
        else
        {
            entity.ConflictReason = ReasonAmountMismatch;
            entity.ConflictDelta = amount - collected;

            await _statusService.ChangeAsync(entity, RequestStatus.PriceDisputed,
                "The customer confirmed a different amount from the one the technician recorded; it needs admin review", ct);
        }

        return await SaveAsync(entity, ct);
    }

    public async Task<RequestDetailsDto> ApproveAsync(Guid id, ApproveRequestRequest request, CancellationToken ct = default)
    {
        var customer = await _customerContext.RequireCurrentAsync(ct);
        var entity = await LoadOwnedAsync(id, customer.Id, ct);

        // Two quick taps on "confirm": the second finds the rating already there and returns a clear message instead of a 500
        if (await _ratings.ExistsForRequestAsync(entity.Id, ct))
            throw new ConflictAppException("الطلب ده اتأكد واتقيّم بالفعل.");

        // Rating is allowed only after the amount is confirmed. The legacy AwaitingApproval state is still allowed for requests created before the update.
        var legacy = entity.Status == RequestStatus.AwaitingApproval;

        if (!legacy && entity.Status is not (RequestStatus.Closed or RequestStatus.PriceDisputed))
            throw new ConflictAppException("التقييم متاح بعد تأكيد المبلغ. أكّد المبلغ الأول.");

        if (request.Stars is < 1 or > 5)
            throw new ValidationAppException("التقييم لازم يكون من 1 لـ 5 نجوم.");

        if (entity.TechnicianProfileId is null)
            throw new ValidationAppException("مفيش فني متعيّن على الطلب.");

        await _ratings.AddAsync(new Rating
        {
            ServiceRequestId = entity.Id,
            TechnicianProfileId = entity.TechnicianProfileId.Value,
            CustomerProfileId = customer.Id,
            Stars = request.Stars,
            Comment = request.Comment?.Trim()
        }, ct);

        if (legacy)
        {
            // Legacy flow: approving was the amount confirmation itself.
            var collected = entity.CollectedAmount ?? entity.TotalAmount;
            entity.CollectedAmount ??= collected;
            entity.ConfirmedAmount ??= collected;
            entity.ConfirmedAt ??= DateTime.UtcNow;
            entity.CompletedAt = DateTime.UtcNow;
            entity.ClosedAt = DateTime.UtcNow;

            await _statusService.ChangeAsync(entity, RequestStatus.Completed, "The customer confirmed the amount and rated the technician", ct);
        }

        return await SaveAsync(entity, ct);
    }

    public async Task<RequestDetailsDto> DisputeAsync(Guid id, DisputeRequestRequest request, CancellationToken ct = default)
    {
        var customer = await _customerContext.RequireCurrentAsync(ct);
        var entity = await LoadOwnedAsync(id, customer.Id, ct);

        if (string.IsNullOrWhiteSpace(request.Reason))
            throw new ValidationAppException("اكتب سبب الاعتراض.");

        var reason = request.Reason.Trim();

        // Repeat of the same objection: 200 with the same state.
        if (entity.Status == RequestStatus.PriceDisputed)
        {
            if (entity.ConflictReason == ReasonCustomerObjection && entity.DisputeReason == reason)
                return await SaveAsync(entity, ct);

            throw new ConflictAppException("الطلب ده فيه اعتراض مفتوح بالفعل، والإدارة بتراجعه.");
        }

        if (entity.Status is not (RequestStatus.AwaitingCustomerConfirmation or RequestStatus.AwaitingApproval))
            throw new ConflictAppException("مفيش مبلغ مستني تأكيدك في الحالة دي.");

        entity.DisputeReason = reason;
        entity.ConflictReason = ReasonCustomerObjection;

        await _statusService.ChangeAsync(entity, RequestStatus.PriceDisputed,
            "The customer objected to the amount; it needs admin intervention", ct);

        return await SaveAsync(entity, ct);
    }

    private async Task<ServiceRequest> LoadOwnedAsync(Guid id, Guid customerProfileId, CancellationToken ct)
    {
        var entity = await _requests.GetByIdAsync(id, ct) ?? throw new NotFoundAppException("الطلب مش موجود.");

        if (entity.CustomerProfileId != customerProfileId)
            throw new ForbiddenAppException("الطلب ده مش بتاعك.");

        return entity;
    }

    private async Task<RequestDetailsDto> SaveAsync(ServiceRequest entity, CancellationToken ct)
    {
        _requests.Update(entity);
        await _unitOfWork.SaveChangesAsync(ct);

        var saved = await _requests.GetByIdWithDetailsAsync(entity.Id, ct) ?? entity;
        return await _dtoFactory.CreateDetailsAsync(saved, ct);
    }
}
