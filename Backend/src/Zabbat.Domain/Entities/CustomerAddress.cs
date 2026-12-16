namespace Zabbat.Domain.Entities;

/// <summary>
/// An address the customer saved to reuse on a request. It belongs to one customer only, and it goes away with them.
/// </summary>
public class CustomerAddress
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid CustomerProfileId { get; set; }
    public CustomerProfile? Customer { get; set; }

    /// <summary>A short name for the place: home, work, the shop...</summary>
    public string Label { get; set; } = string.Empty;

    /// <summary>The address itself, as the customer wrote it.</summary>
    public string Text { get; set; } = string.Empty;

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}
