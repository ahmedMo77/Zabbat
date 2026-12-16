using System.Net;
using System.Net.Mail;
using System.Text;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using Zabbat.Application.Configuration;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Auth.Interfaces;

namespace Zabbat.Infrastructure.Services;

/// <summary>
/// Sends the OTP code over plain SMTP: Gmail SMTP today, any other provider later, by changing settings only.
/// If sending fails it throws with a clear message. The code itself is never written to any log here.
/// </summary>
public class SmtpOtpSender : IOtpChannelSender
{
    private readonly OtpSmtpOptions _options;
    private readonly ILogger<SmtpOtpSender> _logger;

    public SmtpOtpSender(IOptions<OtpDeliveryOptions> options, ILogger<SmtpOtpSender> logger)
    {
        _options = options.Value.Smtp;
        _logger = logger;
    }

    public string Channel => OtpChannels.Smtp;

    public OtpAddressKind AddressKind => OtpAddressKind.Email;

    public async Task SendAsync(string address, string code, CancellationToken ct = default)
    {
        if (!_options.IsConfigured)
        {
            throw new AppException(
                "قناة SMTP متختارة لأكواد التحقق بس إعداداتها ناقصة: Otp:Delivery:Smtp:Host و Port و FromAddress مطلوبين.",
                503);
        }

        if (_options.HasCredentials &&
            (string.IsNullOrWhiteSpace(_options.User) || string.IsNullOrWhiteSpace(_options.Password)))
        {
            throw new AppException(
                "قناة SMTP ناقصة: لو حطيت User لازم تحط Password كمان (App Password لو Gmail).",
                503);
        }

        using var message = new MailMessage();

        try
        {
            message.From = new MailAddress(_options.FromAddress, _options.FromName, Encoding.UTF8);
            message.To.Add(new MailAddress(address));
        }
        catch (FormatException ex)
        {
            _logger.LogError(ex, "SMTP OTP send failed: invalid address configuration");
            throw new AppException("عنوان الإيميل اللي بنبعت منه مش صحيح. راجع Otp:Delivery:Smtp:FromAddress.", 500);
        }

        // We set the Message-ID ourselves so the message can be traced in the inbox and in the provider's reply
        var messageId = $"<{Guid.NewGuid():N}@zabbat.app>";
        message.Headers.Add("Message-ID", messageId);

        message.Subject = "كود التحقق من ظبط";
        message.SubjectEncoding = Encoding.UTF8;
        message.Body = BuildHtml(code);
        message.BodyEncoding = Encoding.UTF8;
        message.IsBodyHtml = true;

        using var client = new SmtpClient(_options.Host, _options.Port)
        {
            DeliveryMethod = SmtpDeliveryMethod.Network,
            EnableSsl = _options.EnableSsl,
            Timeout = Math.Clamp(_options.TimeoutSeconds, 5, 60) * 1000
        };

        if (!string.IsNullOrWhiteSpace(_options.User))
            client.Credentials = new NetworkCredential(_options.User, _options.Password);

        try
        {
            await client.SendMailAsync(message, ct);
            _logger.LogInformation("OTP email accepted by SMTP server {Host}:{Port} for {Destination} (message-id {MessageId})",
                _options.Host, _options.Port, address, messageId);
        }
        catch (OperationCanceledException) when (ct.IsCancellationRequested)
        {
            throw;
        }
        catch (SmtpFailedRecipientException ex)
        {
            _logger.LogError(ex, "SMTP OTP send rejected the recipient {Destination}", address);
            throw new AppException("خدمة الإيميل رفضت العنوان اللي بنبعت منه. جرّب تاني بعد شوية.", 502);
        }
        catch (SmtpException ex)
        {
            _logger.LogError(ex, "SMTP OTP send failed ({Status}) via {Host}:{Port}", ex.StatusCode, _options.Host, _options.Port);
            throw new AppException("مش قادرين نبعت كود التحقق على الإيميل دلوقتي. جرّب تاني بعد شوية.", 502);
        }
        catch (Exception ex) when (ex is InvalidOperationException or IOException or System.Net.Sockets.SocketException)
        {
            _logger.LogError(ex, "SMTP OTP send failed: could not reach {Host}:{Port}", _options.Host, _options.Port);
            throw new AppException("مش قادرين نوصل لخدمة الإيميل دلوقتي. جرّب تاني بعد شوية.", 502);
        }
    }

    private static string BuildHtml(string code) =>
        "<div style=\"font-family:Segoe UI,Arial,sans-serif;direction:rtl;text-align:right\">" +
        "<p>كود التحقق من ظبط:</p>" +
        $"<p style=\"font-size:28px;font-weight:bold;letter-spacing:6px\">{code}</p>" +
        "<p style=\"color:#666\">الكود صالح لدقايق قليلة. لو مش إنت اللي طلبته، تجاهل الرسالة دي.</p>" +
        "</div>";
}
