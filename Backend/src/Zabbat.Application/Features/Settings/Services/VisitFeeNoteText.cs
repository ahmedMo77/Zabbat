using System.Globalization;
using Zabbat.Domain.Enums;

namespace Zabbat.Application.Features.Settings.Services;

/// <summary>
/// The sentence the customer app shows about the visit fee. It is built here, in Arabic, from the settings
/// themselves, so the app never receives English text in the middle of an Arabic screen.
///
/// A note the admin wrote on purpose is left alone: the stored text is only replaced when it is empty or when it is
/// still one of the English sentences earlier versions seeded, which are not something anybody chose.
/// </summary>
public static class VisitFeeNoteText
{
    /// <summary>Sentences earlier versions wrote into the database; they are not the admin's words.</summary>
    private static readonly string[] LegacyEnglishNotes =
    {
        "The visit and inspection fee is 100 EGP, added on top of the repair price.",
        "The visit and inspection fee is set by the admin."
    };

    public static string ForCustomer(string? storedNote, decimal amount, VisitFeeMode mode, string? currency)
    {
        if (!string.IsNullOrWhiteSpace(storedNote) &&
            !LegacyEnglishNotes.Contains(storedNote.Trim(), StringComparer.OrdinalIgnoreCase))
        {
            return storedNote.Trim();
        }

        var money = Money(amount, currency);

        return mode switch
        {
            VisitFeeMode.Free => "الزيارة والكشف مجانًا.",
            VisitFeeMode.IncludedInRepair => $"رسوم الزيارة والكشف {money}، وداخلة جوه سعر التصليح.",
            _ => $"رسوم الزيارة والكشف {money}، وبتتضاف على سعر التصليح."
        };
    }

    private static string Money(decimal amount, string? currency)
    {
        var number = amount.ToString("0.##", CultureInfo.InvariantCulture);

        return string.IsNullOrWhiteSpace(currency) || currency.Equals("EGP", StringComparison.OrdinalIgnoreCase)
            ? $"{number} جنيه"
            : $"{number} {currency.Trim()}";
    }
}
