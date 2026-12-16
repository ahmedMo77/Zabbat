namespace Zabbat.Application.Configuration;

public class JwtOptions
{
    public string Key { get; set; } = string.Empty;
    public string Issuer { get; set; } = "Zabbat";
    public string Audience { get; set; } = "ZabbatApp";
    public int ExpiryDays { get; set; } = 7;
}
