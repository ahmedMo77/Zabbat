namespace Zabbat.Domain.Entities;

/// <summary>
/// A technician the customer saved to their own list. One row per pair, so saving the same technician twice is a
/// no-op rather than a duplicate. The row goes away with the customer or the technician.
/// </summary>
public class CustomerSavedTechnician
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid CustomerProfileId { get; set; }
    public CustomerProfile? Customer { get; set; }

    public Guid TechnicianProfileId { get; set; }
    public TechnicianProfile? Technician { get; set; }

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}
