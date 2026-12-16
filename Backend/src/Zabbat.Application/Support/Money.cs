using Zabbat.Application.Exceptions;

namespace Zabbat.Application.Support;

/// <summary>
/// The money rules in one place: decimal, at most two decimal places, never negative, and with a sensible ceiling.
/// Any amount coming from the customer or the technician has to pass through here before it is stored.
/// </summary>
public static class Money
{
    /// <summary>The ceiling for any amount in the system (EGP). Anything above it is almost certainly a typo.</summary>
    public const decimal MaxAmount = 1_000_000m;

    public static decimal Require(decimal value, string label)
    {
        if (value < 0)
            throw new ValidationAppException($"{label} مينفعش يكون بالسالب.");

        if (value > MaxAmount)
            throw new ValidationAppException($"{label} أكبر من الحد المسموح ({MaxAmount.ToString("N0")}).");

        if (decimal.Round(value, 2) != value)
            throw new ValidationAppException($"{label} لازم يكون بأربع خانات عشرية على الأكثر (زي 150.50).");

        return decimal.Round(value, 2, MidpointRounding.AwayFromZero);
    }
}
