namespace Zabbat.Domain.Entities;

public class RequestPhoto
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid ServiceRequestId { get; set; }
    public ServiceRequest? ServiceRequest { get; set; }
    public string Url { get; set; } = string.Empty;
    public int SortOrder { get; set; }
}
