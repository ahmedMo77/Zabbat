using System.Text.Json;

namespace Zabbat.Presentation.Middleware;

/// <summary>
/// The admin account seeded from environment variables starts with "must change the password".
/// Until it is changed, every route is blocked except changing the password and reading the personal profile.
/// </summary>
public class PasswordChangeRequiredMiddleware
{
    public const string ClaimType = "pwd_change";

    private static readonly string[] AllowedPaths =
    {
        "/api/auth/change-password",
        "/api/auth/me",
        "/api/health"
    };

    private static readonly JsonSerializerOptions JsonOptions = new()
    {
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase
    };

    private readonly RequestDelegate _next;

    public PasswordChangeRequiredMiddleware(RequestDelegate next) => _next = next;

    public async Task InvokeAsync(HttpContext context)
    {
        var user = context.User;

        if (user.Identity?.IsAuthenticated == true &&
            user.HasClaim(c => c.Type == ClaimType && c.Value == "1"))
        {
            var path = context.Request.Path.Value ?? string.Empty;

            // API paths only. The admin web (index.html, JS, CSS, fonts) and the SPA fallback are not
            // guarded here, otherwise the browser could not even load the page that changes the password.
            var isApi = path.StartsWith("/api", StringComparison.OrdinalIgnoreCase);

            var allowed = AllowedPaths.Any(p => p.Equals(path, StringComparison.OrdinalIgnoreCase)) ||
                          path.StartsWith("/swagger", StringComparison.OrdinalIgnoreCase);

            if (isApi && !allowed)
            {
                context.Response.StatusCode = StatusCodes.Status403Forbidden;
                context.Response.ContentType = "application/json; charset=utf-8";

                await context.Response.WriteAsync(JsonSerializer.Serialize(new
                {
                    status = 403,
                    code = "password_change_required",
                    message = "لازم تغيّر الباسورد قبل ما تستخدم النظام."
                }, JsonOptions));

                return;
            }
        }

        await _next(context);
    }
}
