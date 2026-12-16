namespace Zabbat.Domain.Entities;

public class Rating
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid ServiceRequestId { get; set; }
    public ServiceRequest? ServiceRequest { get; set; }
    public Guid TechnicianProfileId { get; set; }
    public TechnicianProfile? Technician { get; set; }
    public Guid CustomerProfileId { get; set; }
    public CustomerProfile? Customer { get; set; }
    public int Stars { get; set; }
    public string? Comment { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}
