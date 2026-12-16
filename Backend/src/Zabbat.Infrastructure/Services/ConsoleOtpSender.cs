using Microsoft.Extensions.Logging;
using Zabbat.Application.Configuration;
using Zabbat.Application.Features.Auth.Interfaces;

namespace Zabbat.Infrastructure.Services;

/// <summary>
/// The development channel: it prints the code to the log instead of sending it. Allowed in development only -
/// the app refuses to start in production if any purpose is still on this channel (see Program.cs).
/// </summary>
public class ConsoleOtpSender : IOtpChannelSender
{
    private readonly ILogger<ConsoleOtpSender> _logger;

    public ConsoleOtpSender(ILogger<ConsoleOtpSender> logger) => _logger = logger;

    public string Channel => OtpChannels.Console;

    public OtpAddressKind AddressKind => OtpAddressKind.Any;

    public Task SendAsync(string address, string code, CancellationToken ct = default)
    {
        _logger.LogInformation("OTP (console channel - development only) for {Destination}: {Code}", address, code);
        return Task.CompletedTask;
    }
}
