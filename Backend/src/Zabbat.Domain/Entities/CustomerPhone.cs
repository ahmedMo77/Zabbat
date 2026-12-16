namespace Zabbat.Domain.Entities;

/// <summary>
/// A contact number for the customer. A customer can have more than one number, and only one of them is the default.
/// The number is not verified by a code - it is contact data chosen when a service request is created.
/// </summary>
public class CustomerPhone
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid CustomerProfileId { get; set; }
    public CustomerProfile? Customer { get; set; }

    public string Phone { get; set; } = string.Empty;

    /// <summary>An optional label for the number: home, work...</summary>
    public string? Label { get; set; }

    /// <summary>The default number used on the request when the customer picks none. Only one at a time.</summary>
    public bool IsDefault { get; set; }

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}
