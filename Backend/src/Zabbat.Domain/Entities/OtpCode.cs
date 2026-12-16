using Zabbat.Domain.Enums;

namespace Zabbat.Domain.Entities;

public class OtpCode
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public string Phone { get; set; } = string.Empty;

    /// <summary>The destination the code was sent to: a mobile number or an email. The code is not accepted for any other destination.</summary>
    public string? Destination { get; set; }
    public string Code { get; set; } = string.Empty;
    public OtpPurpose Purpose { get; set; }
    public int Attempts { get; set; }
    public DateTime ExpiresAt { get; set; }
    public DateTime? ConsumedAt { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public bool IsActive(DateTime now) => ConsumedAt is null && ExpiresAt > now;
}
