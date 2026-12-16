using Zabbat.Domain.Enums;

namespace Zabbat.Domain.Entities;

public class ServiceRequest
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public string RequestNumber { get; set; } = string.Empty;

    public Guid CustomerProfileId { get; set; }
    public CustomerProfile? Customer { get; set; }

    public Guid TradeId { get; set; }
    public Trade? Trade { get; set; }

    public Guid? TechnicianProfileId { get; set; }
    public TechnicianProfile? Technician { get; set; }

    public string Description { get; set; } = string.Empty;
    public string AddressDetails { get; set; } = string.Empty;
    public string ContactPhone { get; set; } = string.Empty;

    /// <summary>The visit fee at the time of the request (a snapshot of the admin settings, re-checked at refusal time).</summary>
    public decimal VisitFeeAmount { get; set; }
    public VisitFeeMode VisitFeeMode { get; set; }
    public string? VisitFeeNote { get; set; }

    /// <summary>
    /// What the technician actually collected from the customer when the repair was refused.
    /// Null means nothing was recorded, so the visit fee is assumed rather than confirmed.
    /// </summary>
    public decimal? VisitFeeCollectedAmount { get; set; }

    /// <summary>When the technician recorded the collected visit fee.</summary>
    public DateTime? VisitFeeCollectedAt { get; set; }

    /// <summary>
    /// The amount the technician entered after the repair. It stays as a copy of <see cref="CollectedAmount"/>
    /// for one release so older clients that still read totalAmount keep working.
    /// </summary>
    public decimal? TotalAmount { get; set; }

    /// <summary>The quote the technician sent before starting (the agreed repair amount).</summary>
    public decimal? QuotedAmount { get; set; }
    public DateTime? QuotedAt { get; set; }

    /// <summary>The amount the technician says was collected from the customer.</summary>
    public decimal? CollectedAmount { get; set; }
    public DateTime? CollectedAt { get; set; }

    /// <summary>The amount the customer confirmed on their side. Comparing it with the collected amount is the heart of the review.</summary>
    public decimal? ConfirmedAmount { get; set; }
    public DateTime? ConfirmedAt { get; set; }

    /// <summary>The reason for the conflict: amount_mismatch (the two amounts differ) or customer_objection (a verbal objection).</summary>
    public string? ConflictReason { get; set; }

    /// <summary>The difference: the amount the customer confirmed minus the amount the technician collected. Positive = the customer confirmed more.</summary>
    public decimal? ConflictDelta { get; set; }

    /// <summary>The admin decision on the dispute: upheld (the amount stands) or adjusted (a corrected amount).</summary>
    public string? Resolution { get; set; }
    public decimal? FinalAmount { get; set; }
    public DateTime? ResolvedAt { get; set; }
    public Guid? ResolvedByUserId { get; set; }

    public string? TechnicianNote { get; set; }
    public string? RefusalReason { get; set; }
    public string? DisputeReason { get; set; }
    public string? CancellationReason { get; set; }

    public RequestStatus Status { get; set; } = RequestStatus.Pending;

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public DateTime? AssignedAt { get; set; }
    public DateTime? OnTheWayAt { get; set; }
    public DateTime? ArrivedAt { get; set; }
    public DateTime? StartedAt { get; set; }
    public DateTime? PriceSubmittedAt { get; set; }
    public DateTime? CompletedAt { get; set; }
    public DateTime? ClosedAt { get; set; }

    public ICollection<RequestPhoto> Photos { get; set; } = new List<RequestPhoto>();
    public ICollection<RequestStatusHistory> History { get; set; } = new List<RequestStatusHistory>();
    public Rating? Rating { get; set; }

    /// <summary>The customer confirmed the amount on their side.</summary>
    public bool CustomerConfirmed => ConfirmedAt is not null;

    /// <summary>The repair amount after excluding the visit fee, according to the settings mode.</summary>
    public decimal? RepairAmount
    {
        get
        {
            var total = TotalAmount ?? CollectedAmount;
            if (total is null) return null;
            if (VisitFeeMode == VisitFeeMode.AddedOnTop)
            {
                var repair = total.Value - VisitFeeAmount;
                return repair < 0 ? 0 : repair;
            }
            return total.Value;
        }
    }
}
