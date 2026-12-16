using System.Security.Claims;
using System.Text;
using System.Text.Json.Serialization;
using System.Threading.RateLimiting;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.DataProtection;
using Microsoft.AspNetCore.HttpOverrides;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.RateLimiting;
using Microsoft.IdentityModel.Tokens;
using Microsoft.OpenApi.Models;
using Zabbat.Application;
using Zabbat.Application.Abstractions.Security;
using Zabbat.Application.Configuration;
using Zabbat.Domain.Enums;
using Zabbat.Infrastructure;
using Zabbat.Infrastructure.Identity;
using Zabbat.Infrastructure.Persistence;
using Zabbat.Presentation.Auth;
using Zabbat.Presentation.Middleware;

var builder = WebApplication.CreateBuilder(args);
var isDevelopment = builder.Environment.IsDevelopment();

// ===== Layers =====
builder.Services.AddApplication();
builder.Services.AddInfrastructure(builder.Configuration);

// ===== Configuration =====
builder.Services.Configure<JwtOptions>(builder.Configuration.GetSection("Jwt"));
builder.Services.Configure<OtpOptions>(builder.Configuration.GetSection("Otp"));
builder.Services.Configure<OtpDeliveryOptions>(builder.Configuration.GetSection(OtpDeliveryOptions.SectionName));
builder.Services.Configure<AppOptions>(builder.Configuration.GetSection("App"));

// The OTP code must never appear in any response outside the Development environment, even if the settings are wrong
builder.Services.PostConfigure<OtpOptions>(options =>
{
    if (!isDevelopment) options.ReturnInResponse = false;
});

// ===== DataProtection =====
// Keys on disk in a private folder beside the site (../private/keys), not in memory: anything protected has to stay
// readable after a restart. Until v12 the key ring lived in memory, so every restart threw the keys away and
// invalidated whatever had been protected with them (Identity token-provider tokens, antiforgery tokens).
// The folder is created when it is missing. If it cannot be created or written, the app still boots on the default
// key ring and logs a warning: an unavailable folder must never stop the site from starting.
var dataProtectionKeysFolder = Path.GetFullPath(
    Path.Combine(builder.Environment.ContentRootPath, "..", "private", "keys"));

string? dataProtectionWarning = null;

var dataProtection = builder.Services
    .AddDataProtection()
    .SetApplicationName("Zabbat");

try
{
    Directory.CreateDirectory(dataProtectionKeysFolder);

    // A folder can exist and still be read-only, so prove it is writable now instead of failing at the first key write
    var probe = Path.Combine(dataProtectionKeysFolder, ".write-probe");
    File.WriteAllText(probe, "ok");
    File.Delete(probe);

    dataProtection
        .PersistKeysToFileSystem(new DirectoryInfo(dataProtectionKeysFolder))
        .SetDefaultKeyLifetime(TimeSpan.FromDays(90));
}
catch (Exception ex)
{
    dataProtectionWarning =
        $"DataProtection: the key folder \"{dataProtectionKeysFolder}\" could not be prepared ({ex.Message}). " +
        "The app is running on the default key ring: anything protected before the next restart will not be readable after it.";
}

// ===== ASP.NET Core Identity =====
builder.Services
    .AddIdentity<AppUser, IdentityRole<Guid>>(options =>
    {
        options.Password.RequiredLength = 6;
        options.Password.RequireDigit = false;
        options.Password.RequireLowercase = false;
        options.Password.RequireUppercase = false;
        options.Password.RequireNonAlphanumeric = false;
        options.User.RequireUniqueEmail = true;
        options.SignIn.RequireConfirmedAccount = false;

        // Temporarily lock the account after repeated failed login attempts
        options.Lockout.AllowedForNewUsers = true;
        options.Lockout.MaxFailedAccessAttempts = 5;
        options.Lockout.DefaultLockoutTimeSpan = TimeSpan.FromMinutes(15);
    })
    .AddEntityFrameworkStores<AppDbContext>()
    .AddDefaultTokenProviders();

// Passwords are stored with bcrypt (and verified against the old Identity hash if one exists, then rehashed on first login)
builder.Services.AddScoped<Microsoft.AspNetCore.Identity.IPasswordHasher<AppUser>, BcryptPasswordHasher>();

// ===== JWT =====
var jwtOptions = builder.Configuration.GetSection("Jwt").Get<JwtOptions>() ?? new JwtOptions();

// The signing key does not go in appsettings. It has to come from the Jwt__Key environment variable (or user-secrets) and be at least 32 bytes
if (string.IsNullOrWhiteSpace(jwtOptions.Key) || Encoding.UTF8.GetByteCount(jwtOptions.Key) < 32)
{
    throw new InvalidOperationException(
        "Jwt:Key is required and must be at least 32 characters long. Set it in an environment variable named Jwt__Key (or with dotnet user-secrets in development). " +
        "The key is never put in appsettings.json.");
}

// ===== Admin =====
// There is no admin email or password in the code or the settings. The account is seeded once on the first run
// from the Admin__Email and Admin__Password environment variables (DbInitializer refuses to start if they are missing).

builder.Services
    .AddAuthentication(options =>
    {
        options.DefaultAuthenticateScheme = JwtBearerDefaults.AuthenticationScheme;
        options.DefaultChallengeScheme = JwtBearerDefaults.AuthenticationScheme;
    })
    .AddJwtBearer(options =>
    {
        options.TokenValidationParameters = new TokenValidationParameters
        {
            ValidateIssuer = true,
            ValidIssuer = jwtOptions.Issuer,
            ValidateAudience = true,
            ValidAudience = jwtOptions.Audience,
            ValidateIssuerSigningKey = true,
            IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtOptions.Key)),
            ValidateLifetime = true,
            ClockSkew = TimeSpan.FromMinutes(2),
            NameClaimType = ClaimTypes.Name,
            RoleClaimType = ClaimTypes.Role
        };
    });

builder.Services.AddAuthorization();
builder.Services.AddHttpContextAccessor();
builder.Services.AddScoped<ICurrentUser, CurrentUser>();

// ===== CORS =====
// In development we allow local ports. In production Cors:AllowedOrigins must be set to the real domains.
var allowedOrigins = builder.Configuration.GetSection("Cors:AllowedOrigins").Get<string[]>() ?? Array.Empty<string>();

if (!isDevelopment && allowedOrigins.Length == 0)
{
    throw new InvalidOperationException(
        "Cors:AllowedOrigins must be set in production (the admin and app domains). AllowAnyOrigin is not allowed in production.");
}

builder.Services.AddCors(options =>
    options.AddPolicy("App", policy =>
    {
        if (isDevelopment && allowedOrigins.Length == 0)
            policy.AllowAnyOrigin().AllowAnyHeader().AllowAnyMethod();
        else
            policy.WithOrigins(allowedOrigins).AllowAnyHeader().AllowAnyMethod();
    }));

// ===== OTP delivery channel =====
// Every purpose has a channel, and that channel has to exist and be configured. Console is not allowed in production (it prints the code into the log),
// and a channel with missing settings stops the app from starting - better than a user waiting for a code that never arrives.
var otpDelivery = builder.Configuration.GetSection(OtpDeliveryOptions.SectionName).Get<OtpDeliveryOptions>()
                  ?? new OtpDeliveryOptions();

foreach (var purpose in Enum.GetValues<OtpPurpose>())
{
    var channel = otpDelivery.ResolveChannel(purpose);

    if (channel.Equals(OtpChannels.Console, StringComparison.OrdinalIgnoreCase))
    {
        if (!isDevelopment)
        {
            throw new InvalidOperationException(
                $"The OTP channel for purpose {purpose} is Console, which is for development only. " +
                $"Set Otp:Delivery:DefaultChannel (or Otp:Delivery:Channels:{purpose}) to Email before deploying.");
        }

        continue;
    }

    if (channel.Equals(OtpChannels.Email, StringComparison.OrdinalIgnoreCase))
    {
        if (!otpDelivery.Email.IsConfigured)
        {
            throw new InvalidOperationException(
                "The email channel is selected for OTP codes but its settings are incomplete: " +
                "Otp:Delivery:Email:ApiKey and Otp:Delivery:Email:FromAddress (environment variables Otp__Delivery__Email__ApiKey and Otp__Delivery__Email__FromAddress).");
        }

        continue;
    }

    if (channel.Equals(OtpChannels.Smtp, StringComparison.OrdinalIgnoreCase))
    {
        if (!otpDelivery.Smtp.IsConfigured)
        {
            throw new InvalidOperationException(
                "The SMTP channel is selected for OTP codes but its settings are incomplete: Otp:Delivery:Smtp:Host, Port and FromAddress " +
                "(environment variables Otp__Delivery__Smtp__Host, Otp__Delivery__Smtp__Port and Otp__Delivery__Smtp__FromAddress).");
        }

        if (otpDelivery.Smtp.HasCredentials &&
            (string.IsNullOrWhiteSpace(otpDelivery.Smtp.User) || string.IsNullOrWhiteSpace(otpDelivery.Smtp.Password)))
        {
            throw new InvalidOperationException(
                "The SMTP channel is selected: User and Password must be set together (for Gmail, an App Password from the account security settings).");
        }

        continue;
    }

    if (channel.Equals(OtpChannels.Sms, StringComparison.OrdinalIgnoreCase))
    {
        throw new InvalidOperationException(
            $"The SMS channel for purpose {purpose} is not connected to a provider yet. Choose Email for now, or add an SMS provider that implements IOtpChannelSender.");
    }

    throw new InvalidOperationException(
        $"Unknown OTP channel \"{channel}\" (purpose {purpose}). Available: Console, Email, Smtp, Sms.");
}

// ===== Rate limiting =====
// A per-IP limit on the login and OTP routes. The per-number/per-email limit lives in IOtpThrottle inside the services.
builder.Services.AddRateLimiter(options =>
{
    options.RejectionStatusCode = StatusCodes.Status429TooManyRequests;

    options.AddPolicy("auth", httpContext =>
        RateLimitPartition.GetFixedWindowLimiter(
            partitionKey: httpContext.Connection.RemoteIpAddress?.ToString() ?? "unknown",
            factory: _ => new FixedWindowRateLimiterOptions
            {
                PermitLimit = 60,
                Window = TimeSpan.FromMinutes(1),
                QueueLimit = 0
            }));

    options.OnRejected = async (context, token) =>
    {
        context.HttpContext.Response.StatusCode = StatusCodes.Status429TooManyRequests;
        context.HttpContext.Response.ContentType = "application/json; charset=utf-8";
        await context.HttpContext.Response.WriteAsync(
            "{\"status\":429,\"message\":\"محاولات كتير في وقت قصير. استنى دقيقة وجرّب تاني.\"}", token);
    };
});

// ===== Enums are serialized to JSON as strings ("Completed"), not numbers =====
builder.Services
    .AddControllers()
    .AddJsonOptions(options =>
        options.JsonSerializerOptions.Converters.Add(new JsonStringEnumConverter()))
    .ConfigureApiBehaviorOptions(options =>
    {
        // Model binding failures (a malformed body, a missing field, a NaN amount) would otherwise reach the user as
        // an English ProblemDetails. The apps are Arabic, so the message is Arabic and the shape matches the rest of
        // the API: { status, code, message, errors }.
        options.InvalidModelStateResponseFactory = context =>
        {
            var errors = context.ModelState
                .Where(e => e.Value?.Errors.Count > 0)
                .ToDictionary(
                    e => e.Key,
                    e => e.Value!.Errors.Select(x => "القيمة مش صحيحة.").ToArray());

            return new Microsoft.AspNetCore.Mvc.BadRequestObjectResult(new
            {
                status = 400,
                code = "invalid_request",
                message = "البيانات المرسلة مش صحيحة. راجع الحقول وجرّب تاني.",
                errors
            });
        };
    });

// ===== Health checks (these also confirm the database is reachable) =====
builder.Services.AddHealthChecks()
    .AddDbContextCheck<AppDbContext>("database");

builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen(options =>
{
    options.SwaggerDoc("v1", new OpenApiInfo
    {
        Title = "Zabbat API",
        Version = "v1",
        Description = "Zabbat backend: requests, technicians, trades, settings, dashboard."
    });

    options.AddSecurityDefinition("Bearer", new OpenApiSecurityScheme
    {
        Name = "Authorization",
        Type = SecuritySchemeType.Http,
        Scheme = "bearer",
        BearerFormat = "JWT",
        In = ParameterLocation.Header,
        Description = "Paste the token here without the word Bearer"
    });

    options.AddSecurityRequirement(new OpenApiSecurityRequirement
    {
        {
            new OpenApiSecurityScheme
            {
                Reference = new OpenApiReference { Type = ReferenceType.SecurityScheme, Id = "Bearer" }
            },
            new List<string>()
        }
    });
});

var app = builder.Build();

if (dataProtectionWarning is null)
    app.Logger.LogInformation("DataProtection keys are persisted in {Folder}", dataProtectionKeysFolder);
else
    app.Logger.LogWarning("{Warning}", dataProtectionWarning);

// The backend runs behind a reverse proxy (IIS/MonsterASP, nginx, Cloudflare) in production.
// X-Forwarded-For and X-Forwarded-Proto are trusted only from the proxies listed here. A proxy on the same
// machine connects over loopback, so loopback stays trusted (the same default ASP.NET ships with); any other
// proxy has to be named in ForwardedHeaders:KnownProxies (or ForwardedHeaders__KnownProxies__0).
// Without this the app sees every request as plain http from one address: no HSTS, and every visitor shares a
// single throttle bucket, so ten wrong passwords anywhere would lock sign-in for everybody.
var forwardedOptions = new ForwardedHeadersOptions
{
    ForwardedHeaders = ForwardedHeaders.XForwardedFor | ForwardedHeaders.XForwardedProto,
    ForwardLimit = 1
};

var trustedProxies = builder.Configuration.GetSection("ForwardedHeaders:KnownProxies").Get<string[]>();

if (trustedProxies is { Length: > 0 })
{
    foreach (var proxy in trustedProxies)
    {
        if (System.Net.IPAddress.TryParse(proxy?.Trim(), out var parsed))
            forwardedOptions.KnownProxies.Add(parsed);
    }
}
else
{
    // Same-machine proxy: trust loopback only, exactly as the framework default does.
    forwardedOptions.KnownNetworks.Add(new Microsoft.AspNetCore.HttpOverrides.IPNetwork(System.Net.IPAddress.Loopback, 8));
    forwardedOptions.KnownNetworks.Add(new Microsoft.AspNetCore.HttpOverrides.IPNetwork(System.Net.IPAddress.IPv6Loopback, 128));
}

app.UseForwardedHeaders(forwardedOptions);

app.UseMiddleware<ExceptionHandlingMiddleware>();

if (isDevelopment)
{
    app.UseSwagger();
    app.UseSwaggerUI(options =>
    {
        options.SwaggerEndpoint("/swagger/v1/swagger.json", "Zabbat API v1");
        options.DocumentTitle = "Zabbat API";
    });
}
else
{
    app.UseHsts();
    app.UseHttpsRedirection();
}

app.UseCors("App");

// The admin web is served by this same app from wwwroot: one site, no second host, no cross-origin calls.
// Static files are handled here, before authentication, so they are never blocked by auth or by the
// forced-password-change middleware.
app.UseDefaultFiles();
app.UseStaticFiles();

app.UseRateLimiter();
app.UseAuthentication();

// An admin who has not changed the password yet: everything is blocked except changing the password
app.UseMiddleware<PasswordChangeRequiredMiddleware>();

app.UseAuthorization();

app.MapControllers();

// Client-side routes: any path that is not a real file and not under /api returns index.html with 200,
// so a refresh or a deep link such as /login or /requests/abc lands on the admin app.
// Anything under /api stays JSON: an unknown API route is a 404 JSON body, never the HTML app.
app.MapFallback(async context =>
{
    var path = context.Request.Path.Value ?? "/";

    if (path.StartsWith("/api", StringComparison.OrdinalIgnoreCase))
    {
        context.Response.StatusCode = StatusCodes.Status404NotFound;
        await context.Response.WriteAsJsonAsync(new
        {
            status = 404,
            code = "not_found",
            message = "المسار المطلوب مش موجود."
        });
        return;
    }

    var webRoot = Path.GetFullPath(app.Environment.WebRootPath ?? Path.Combine(app.Environment.ContentRootPath, "wwwroot"));
    var requested = Path.GetFullPath(Path.Combine(webRoot, path.TrimStart('/')));

    // A real folder that carries its own index.html wins over the single-page app, so /admin and /admin/
    // open the admin bundle instead of the customer app. The catch-all endpoint is matched before the
    // default-document middleware can rewrite a folder request, which is why this check lives here.
    // Anything that resolves outside the webroot is ignored.
    var index = Path.Combine(webRoot, "index.html");

    if (requested.StartsWith(webRoot + Path.DirectorySeparatorChar, StringComparison.Ordinal) &&
        Directory.Exists(requested))
    {
        var folderIndex = Path.Combine(requested, "index.html");

        if (File.Exists(folderIndex))
        {
            index = folderIndex;
        }
    }

    if (!File.Exists(index))
    {
        context.Response.StatusCode = StatusCodes.Status404NotFound;
        await context.Response.WriteAsJsonAsync(new
        {
            status = 404,
            code = "not_found",
            message = "The admin web was not published with this build."
        });
        return;
    }

    context.Response.ContentType = "text/html; charset=utf-8";
    await context.Response.SendFileAsync(index);
});

// First run: creates the database and seeds the roles, the admin, the trades and the settings
await DbInitializer.InitializeAsync(app.Services);

app.Run();
