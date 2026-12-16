using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using Zabbat.Application.Configuration;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Auth.Interfaces;
using Zabbat.Application.Features.Auth.Models;
using Zabbat.Domain.Enums;

namespace Zabbat.Infrastructure.Services;

/// <summary>
/// Picks the channel configured for the purpose from settings and hands the code to that channel.
/// The channel decides the final destination: Email goes to the destination's email, anything else goes to the mobile number.
/// </summary>
public class OtpSenderRouter : IOtpSender
{
    private readonly IReadOnlyList<IOtpChannelSender> _channels;
    private readonly OtpDeliveryOptions _options;
    private readonly ILogger<OtpSenderRouter> _logger;

    public OtpSenderRouter(
        IEnumerable<IOtpChannelSender> channels,
        IOptions<OtpDeliveryOptions> options,
        ILogger<OtpSenderRouter> logger)
    {
        _channels = channels.ToList();
        _options = options.Value;
        _logger = logger;
    }

    public async Task SendAsync(OtpPurpose purpose, OtpDestination destination, string code, CancellationToken ct = default)
    {
        var channelName = _options.ResolveChannel(purpose);

        var sender = _channels.FirstOrDefault(c => string.Equals(c.Channel, channelName, StringComparison.OrdinalIgnoreCase))
                     ?? throw new AppException(
                         $"قناة إرسال كود غير معروفة \"{channelName}\". راجع Otp:Delivery في الإعدادات.",
                         500);

        var address = sender.AddressKind switch
        {
            OtpAddressKind.Email => destination.Email,
            OtpAddressKind.Phone => destination.Phone,
            _ => string.IsNullOrWhiteSpace(destination.Phone) ? destination.Email : destination.Phone
        };

        if (string.IsNullOrWhiteSpace(address))
        {
            throw new AppException(
                $"الغرض {purpose} بيستخدم قناة {sender.Channel} بس مفيش عنوان يتبعت عليه. راجع إعدادات القناة.",
                500);
        }

        _logger.LogInformation("Sending OTP for {Purpose} through {Channel}", purpose, sender.Channel);

        await sender.SendAsync(address!, code, ct);
    }
}
