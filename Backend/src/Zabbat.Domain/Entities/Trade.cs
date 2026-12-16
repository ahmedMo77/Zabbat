namespace Zabbat.Domain.Entities;

/// <summary>
/// A trade (electrical, plumbing, carpentry...). The admin adds them and suspends them.
/// </summary>
public class Trade
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public string Name { get; set; } = string.Empty;
    public string? IconKey { get; set; }
    public string? Description { get; set; }
    public bool IsActive { get; set; } = true;
    public int SortOrder { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public ICollection<TechnicianTrade> Technicians { get; set; } = new List<TechnicianTrade>();
}
