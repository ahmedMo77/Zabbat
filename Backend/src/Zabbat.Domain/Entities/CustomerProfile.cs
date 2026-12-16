namespace Zabbat.Domain.Entities;

public class CustomerProfile
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string? NationalId { get; set; }
    public string? DefaultAddress { get; set; }
    public bool IsBlocked { get; set; }
    public string? BlockReason { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    /// <summary>The contact numbers. The default number is used on the request when the customer picks no other.</summary>
    public ICollection<CustomerPhone> Phones { get; set; } = new List<CustomerPhone>();

    public ICollection<ServiceRequest> Requests { get; set; } = new List<ServiceRequest>();

    /// <summary>The default number, or the first recorded number when there is no default. It can be null when there are no numbers.</summary>
    public string? DefaultPhone() =>
        Phones.FirstOrDefault(p => p.IsDefault)?.Phone ?? Phones.FirstOrDefault()?.Phone;
}
