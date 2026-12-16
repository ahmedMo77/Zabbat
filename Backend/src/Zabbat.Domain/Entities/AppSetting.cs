using Zabbat.Domain.Enums;

namespace Zabbat.Domain.Entities;

/// <summary>
/// Platform settings (a single row). The admin uses it to change the visit fee and how it is calculated.
/// The visit fee is set by the admin only; the technician has no write path to it.
/// </summary>
public class AppSetting
{
    public const int SingletonId = 1;

    public int Id { get; set; } = SingletonId;

    /// <summary>The base visit fee (in per-trade mode it is required for trades that have no fee of their own).</summary>
    public decimal VisitFeeAmount { get; set; } = 100m;

    /// <summary>Whether the visit fee is the same for every trade or set per trade.</summary>
    public VisitFeeBasis VisitFeeBasis { get; set; } = VisitFeeBasis.Fixed;

    /// <summary>Whether the visit fee is added on top of the repair price, included in it, or free.</summary>
    public VisitFeeMode VisitFeeMode { get; set; } = VisitFeeMode.AddedOnTop;

    public string? VisitFeeNote { get; set; }
    public string Currency { get; set; } = "EGP";
    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;
    public Guid? UpdatedByUserId { get; set; }
}
