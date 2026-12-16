namespace Zabbat.Application.Support;

public static class PhoneNumber
{
    /// <summary>Digits only, in Egyptian form starting with 0 when it arrived as +20.</summary>
    public static string Normalize(string? input)
    {
        if (string.IsNullOrWhiteSpace(input)) return string.Empty;
        var digits = new string(input.Where(char.IsDigit).ToArray());
        if (digits.StartsWith("0020")) digits = digits.Substring(4);
        else if (digits.StartsWith("20") && digits.Length == 12) digits = digits.Substring(2);
        if (digits.Length == 10 && digits.StartsWith("1")) digits = "0" + digits;
        return digits;
    }

    public static bool IsValid(string normalized) =>
        normalized.Length is >= 10 and <= 15 && normalized.All(char.IsDigit);
}
