namespace Zabbat.Application.Configuration;

public class OtpOptions
{
    public int Length { get; set; } = 4;
    public int ExpiryMinutes { get; set; } = 5;
    public int MaxAttempts { get; set; } = 5;
    /// <summary>
    /// When true the code is returned in the response. Off by default, so a missing setting can never leak a code;
    /// appsettings.Development.json turns it on for local work, and Program.cs forces it off outside Development.
    /// </summary>
    public bool ReturnInResponse { get; set; } = false;
}
