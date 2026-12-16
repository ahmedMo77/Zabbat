namespace Zabbat.Domain.Enums;

/// <summary>
/// How the visit and inspection fee is treated alongside the repair price.
/// </summary>
public enum VisitFeeMode
{
    AddedOnTop = 0,       // Added on top of the repair price
    IncludedInRepair = 1, // Included in the repair price
    Free = 2              // Free
}
