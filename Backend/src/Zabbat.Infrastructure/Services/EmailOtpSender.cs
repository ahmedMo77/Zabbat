using System.Net.Http.Headers;
using System.Net.Http.Json;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using Zabbat.Application.Configuration;
using Zabbat.Application.Exceptions;
using Zabbat.Application.Features.Auth.Interfaces;

namespace Zabbat.Infrastructure.Services;

/// <summary>
/// Sends the OTP code by email through Resend (HTTPS API, no SMTP).
/// If the provider rejects or does not answer, it throws with a clear message - no path returns a fake success.
/// The code itself is never written to any log here.
/// </summary>
public class EmailOtpSender : IOtpChannelSender
{
    private readonly IHttpClientFactory _httpClientFactory;
    private readonly OtpEmailOptions _options;
    private readonly ILogger<EmailOtpSender> _logger;

    public EmailOtpSender(IHttpClientFactory httpClientFactory, IOptions<OtpDeliveryOptions> options, ILogger<EmailOtpSender> logger)
    {
        _httpClientFactory = httpClientFactory;
        _options = options.Value.Email;
        _logger = logger;
    }

    public string Channel => OtpChannels.Email;

    public OtpAddressKind AddressKind => OtpAddressKind.Email;

    public async Task SendAsync(string address, string code, CancellationToken ct = default)
    {
        if (!_options.IsConfigured)
        {
            throw new AppException(
                "قناة الإيميل متختارة لأكواد التحقق بس إعداداتها ناقصة: Otp:Delivery:Email:ApiKey و Otp:Delivery:Email:FromAddress مطلوبين.",
                503);
        }

        var payload = new Dictionary<string, object?>
        {
            ["from"] = string.IsNullOrWhiteSpace(_options.FromName)
                ? _options.FromAddress
                : $"{_options.FromName} <{_options.FromAddress}>",
            ["to"] = new[] { address },
            ["subject"] = "كود التحقق من ظبط",
            ["text"] = BuildText(code),
            ["html"] = BuildHtml(code)
        };

        var url = $"{_options.BaseUrl.TrimEnd('/')}/emails";
        var client = _httpClientFactory.CreateClient("otp-email");

        using var timeout = CancellationTokenSource.CreateLinkedTokenSource(ct);
        timeout.CancelAfter(TimeSpan.FromSeconds(Math.Clamp(_options.TimeoutSeconds, 5, 60)));

        using var request = new HttpRequestMessage(HttpMethod.Post, url);
        request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", _options.ApiKey);
        request.Content = JsonContent.Create(payload);

        HttpResponseMessage response;

        try
        {
            response = await client.SendAsync(request, timeout.Token);
        }
        catch (OperationCanceledException) when (!ct.IsCancellationRequested)
        {
            _logger.LogError("Email OTP send timed out after {Seconds}s ({Url})", _options.TimeoutSeconds, url);
            throw new AppException("خدمة الإيميل اتأخرت ومردّتش. جرّب تاني بعد شوية.", 502);
        }
        catch (HttpRequestException ex)
        {
            _logger.LogError(ex, "Email OTP send failed: could not reach {Url}", url);
            throw new AppException("مش قادرين نوصل لخدمة الإيميل دلوقتي. جرّب تاني بعد شوية.", 502);
        }

        using (response)
        {
            if (response.IsSuccessStatusCode)
            {
                _logger.LogInformation("OTP email accepted by provider for {Destination}", address);
                return;
            }

            var body = await response.Content.ReadAsStringAsync(ct);
            _logger.LogError(
                "Email OTP send rejected by provider ({Status}): {Body}",
                (int)response.StatusCode,
                body.Length > 500 ? body[..500] : body);

            throw new AppException("خدمة الإيميل رفضت تبعت الكود. جرّب تاني بعد شوية.", 502);
        }
    }

    private static string BuildText(string code) =>
        $"كود التحقق من ظبط: {code}\nالكود صالح لدقايق قليلة. لو مش إنت اللي طلبته، تجاهل الرسالة دي.";

    private static string BuildHtml(string code) =>
        "<div style=\"font-family:Segoe UI,Arial,sans-serif;direction:rtl;text-align:right\">" +
        "<p>كود التحقق من ظبط:</p>" +
        $"<p style=\"font-size:28px;font-weight:bold;letter-spacing:6px\">{code}</p>" +
        "<p style=\"color:#666\">الكود صالح لدقايق قليلة. لو مش إنت اللي طلبته، تجاهل الرسالة دي.</p>" +
        "</div>";
}
