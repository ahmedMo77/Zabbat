namespace Zabbat.Domain.Enums;

/// <summary>
/// How the visit fee itself is determined: one fixed amount for all requests, or an amount per trade.
/// (This is different from <see cref="VisitFeeMode"/>, which says how the fee is treated alongside the repair price.)
/// </summary>
public enum VisitFeeBasis
{
    Fixed = 0,   // One amount for every trade
    PerTrade = 1 // An amount per trade, and the base amount applies to trades with no amount of their own
}
