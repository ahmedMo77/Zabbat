using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Requests.DTOs;

public record CreateRequestRequest(
    Guid TradeId,
    string Description,
    string AddressDetails,
    string? ContactPhone = null,
    List<string>? PhotoUrls = null);

public record AssignRequestRequest(Guid TechnicianId, string? Note = null);

/// <summary>The quote the technician sends before the repair.</summary>
public record QuoteJobRequest(decimal QuotedAmount, string? Note = null);

/// <summary>
/// The amount the technician collected. <c>collectedAmount</c> is the new name,
/// and <c>totalAmount</c> is still accepted as the old name for one release.
/// </summary>
public record CompleteJobRequest(decimal? CollectedAmount = null, decimal? TotalAmount = null, string? Note = null);

/// <summary>
/// The technician records the customer's refusal. <c>collectedFee</c> is what he actually took for the
/// visit and inspection; leave it out when nothing was collected, and the admin sees the fee as assumed.
/// </summary>
public record RefuseJobRequest(string Reason, decimal? CollectedFee = null);

/// <summary>
/// The customer's confirmation of the amount the technician recorded. The amount is nullable on purpose: a body
/// without it has to be rejected, not read as zero, otherwise a confirm that forgets the amount would look like a
/// disagreement and turn the request into a price dispute.
/// </summary>
public record ConfirmAmountRequest(decimal? Amount = null);

public record ApproveRequestRequest(int Stars, string? Comment = null);

public record DisputeRequestRequest(string Reason);

/// <summary>Action: reopen | complete | refuse (the legacy path for resolving a dispute)</summary>
public record ResolveDisputeRequest(string Action, decimal? TotalAmount = null, string? Note = null);

/// <summary>The admin's resolution of the dispute: resolution = upheld | adjusted.</summary>
public record ResolveConflictRequest(string Resolution, decimal? FinalAmount = null, string? Note = null);

public record CancelRequestRequest(string? Reason = null);

public record VisitFeeDto(decimal Amount, VisitFeeMode Mode, string ModeLabel, string? Note);

public record TechnicianCardDto(
    Guid Id,
    string FullName,
    string Phone,
    double RatingAverage,
    int RatingsCount,
    IReadOnlyList<string> Trades,
    bool IsAvailable);

public record RequestPhotoDto(Guid Id, string Url);

public record RequestHistoryItemDto(RequestStatus Status, string Label, DateTime ChangedAt, string? Note);

public record RequestSummaryDto(
    Guid Id,
    string RequestNumber,
    Guid TradeId,
    string TradeName,
    RequestStatus Status,
    string StatusLabel,
    DateTime CreatedAt,
    decimal VisitFeeAmount,
    VisitFeeMode VisitFeeMode,
    string VisitFeeModeLabel,
    decimal? TotalAmount,
    decimal? RepairAmount,
    string? TechnicianName,
    string? AddressDetails,
    string? CustomerName = null,
    decimal? QuotedAmount = null,
    DateTime? QuotedAt = null,
    decimal? CollectedAmount = null,
    decimal? ConfirmedAmount = null,
    DateTime? ConfirmedAt = null,
    string? ConflictReason = null,
    decimal? ConflictDelta = null,
    string? Resolution = null,
    decimal? FinalAmount = null,
    bool CustomerConfirmed = false,
    DateTime? ClosedAt = null,
    decimal? VisitFeeCollectedAmount = null,
    DateTime? VisitFeeCollectedAt = null);

public record CustomerBriefDto(Guid Id, string FullName, string? Phone, int RequestsCount);

public record RatingBriefDto(int Stars, string? Comment, DateTime CreatedAt);

public record RequestDetailsDto(
    Guid Id,
    string RequestNumber,
    Guid TradeId,
    string TradeName,
    RequestStatus Status,
    string StatusLabel,
    string Description,
    string AddressDetails,
    string ContactPhone,
    DateTime CreatedAt,
    DateTime? AssignedAt,
    DateTime? OnTheWayAt,
    DateTime? ArrivedAt,
    DateTime? StartedAt,
    DateTime? PriceSubmittedAt,
    DateTime? CompletedAt,
    DateTime? ClosedAt,
    VisitFeeDto VisitFee,
    decimal? TotalAmount,
    decimal? RepairAmount,
    string? TechnicianNote,
    string? RefusalReason,
    string? DisputeReason,
    string? CancellationReason,
    bool CanCustomerCancel,
    CustomerBriefDto Customer,
    TechnicianCardDto? Technician,
    IReadOnlyList<RequestPhotoDto> Photos,
    IReadOnlyList<RequestHistoryItemDto> History,
    RatingBriefDto? Rating,
    decimal? QuotedAmount = null,
    DateTime? QuotedAt = null,
    decimal? CollectedAmount = null,
    DateTime? CollectedAt = null,
    decimal? ConfirmedAmount = null,
    DateTime? ConfirmedAt = null,
    string? ConflictReason = null,
    decimal? ConflictDelta = null,
    string? Resolution = null,
    decimal? FinalAmount = null,
    DateTime? ResolvedAt = null,
    Guid? ResolvedByUserId = null,
    bool CustomerConfirmed = false,
    decimal? VisitFeeCollectedAmount = null,
    DateTime? VisitFeeCollectedAt = null);

/// <summary>A page of admin requests, returned with the total count so the UI can paginate.</summary>
public record AdminRequestPageDto(
    IReadOnlyList<RequestSummaryDto> Items,
    int Total,
    int Page,
    int PageSize,
    int TotalPages,
    int Skip,
    int Take);
