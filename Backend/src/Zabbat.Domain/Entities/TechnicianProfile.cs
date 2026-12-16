namespace Zabbat.Domain.Entities;

/// <summary>
/// The technician profile. The account is created by the admin only, and there is no technician sign-up from the app.
/// </summary>
public class TechnicianProfile
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string Phone { get; set; } = string.Empty;
    public string? NationalId { get; set; }
    public bool IsSuspended { get; set; }
    public string? SuspensionReason { get; set; }
    public bool IsAvailable { get; set; } = true;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public ICollection<TechnicianTrade> Trades { get; set; } = new List<TechnicianTrade>();
    public ICollection<Rating> Ratings { get; set; } = new List<Rating>();
    public ICollection<ServiceRequest> Requests { get; set; } = new List<ServiceRequest>();
}
