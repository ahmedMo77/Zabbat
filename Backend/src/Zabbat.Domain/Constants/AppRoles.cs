namespace Zabbat.Domain.Constants;

public static class AppRoles
{
    public const string Admin = "Admin";
    public const string Customer = "Customer";
    public const string Technician = "Technician";

    public static readonly string[] All = { Admin, Customer, Technician };
}
