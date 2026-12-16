namespace Zabbat.Domain.Entities;

public class TechnicianTrade
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid TechnicianProfileId { get; set; }
    public TechnicianProfile? Technician { get; set; }
    public Guid TradeId { get; set; }
    public Trade? Trade { get; set; }
}
