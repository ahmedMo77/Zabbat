namespace Zabbat.Domain.Entities;

/// <summary>
/// One row per day, holding the last request number used that day. The number is taken by a single atomic
/// upsert, so two requests created at the same moment can never receive the same number.
/// </summary>
public class RequestNumberCounter
{
    /// <summary>The day part of the request number, as yyyyMMdd.</summary>
    public string Day { get; set; } = string.Empty;

    /// <summary>The last number handed out that day.</summary>
    public int LastNumber { get; set; }
}
