namespace Zabbat.Domain.Entities;

/// <summary>The visit fee for a specific trade (used when the visit fee settings are "per trade").</summary>
public class TradeVisitFee
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid TradeId { get; set; }
    public Trade? Trade { get; set; }
    public decimal Amount { get; set; }
}
