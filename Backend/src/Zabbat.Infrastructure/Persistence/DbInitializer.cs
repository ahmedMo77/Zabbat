using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging;
using Zabbat.Application.Support;
using Zabbat.Domain.Constants;
using Zabbat.Domain.Entities;
using Zabbat.Domain.Enums;
using Zabbat.Infrastructure.Identity;

namespace Zabbat.Infrastructure.Persistence;

public static class DbInitializer
{
    /// <summary>Creates the database if it does not exist, and seeds the roles, the admin, the trades and the settings.</summary>
    public static async Task InitializeAsync(IServiceProvider services, CancellationToken ct = default)
    {
        using var scope = services.CreateScope();
        var provider = scope.ServiceProvider;

        var db = provider.GetRequiredService<AppDbContext>();
        var configuration = provider.GetRequiredService<IConfiguration>();
        var logger = provider.GetRequiredService<ILoggerFactory>().CreateLogger("Zabbat.DbInitializer");

        // The project has migrations now. Postgres (production) applies them with MigrateAsync.
        // SQLite (local development) still builds the schema from the model with EnsureCreated, so zabbat.db is created from scratch,
        // and if the project ever has no migrations this falls back to EnsureCreated as well.
        try
        {
            // Postgres with migrations -> MigrateAsync. Otherwise (SQLite, or no migrations) -> EnsureCreated.
            var isSqlite = (db.Database.ProviderName ?? string.Empty)
                .Contains("Sqlite", StringComparison.OrdinalIgnoreCase);
            var hasMigrations = db.Database.GetMigrations().Any();

            if (hasMigrations && !isSqlite)
                await db.Database.MigrateAsync(ct);
            else
                await db.Database.EnsureCreatedAsync(ct);
        }
        catch (Exception ex)
        {
            logger.LogCritical(ex,
                "Could not reach the database ({Provider}). Check ConnectionStrings and Database:Provider in appsettings.json.",
                db.Database.ProviderName);
            throw;
        }

        // Rows left in a status that v12 removed (the quote statuses) cannot be moved by anybody in the new flow.
        // They are moved once, here, before the app starts serving.
        await LegacyStatusNormalizer.RunAsync(db, logger, ct);

        // The same sweep for the visit-fee note: rows created before v12 carry the English sentence
        await LegacyStatusNormalizer.NormalizeVisitFeeNotesAsync(db, logger, ct);

        await SeedRolesAsync(provider);
        await SeedAdminAsync(provider, configuration, logger);
        await SeedTradesAsync(db, logger, ct);
        await SeedSettingsAsync(db, logger, ct);

        logger.LogInformation("Zabbat database is ready.");
    }

    private static async Task SeedRolesAsync(IServiceProvider provider)
    {
        var roles = provider.GetRequiredService<RoleManager<IdentityRole<Guid>>>();

        foreach (var role in AppRoles.All)
        {
            if (!await roles.RoleExistsAsync(role))
                await roles.CreateAsync(new IdentityRole<Guid>(role));
        }
    }

    /// <summary>
    /// The admin is seeded once only, on the first run, from environment variables on the server (Admin__Email and Admin__Password).
    /// There is no admin password or email in the code or the settings, and the password is stored hashed (bcrypt) only.
    /// </summary>
    private static async Task SeedAdminAsync(IServiceProvider provider, IConfiguration configuration, ILogger logger)
    {
        var users = provider.GetRequiredService<UserManager<AppUser>>();

        // Is there an admin already? Then the environment variables are not needed at all.
        var admins = await users.GetUsersInRoleAsync(AppRoles.Admin);
        if (admins.Count > 0) return;

        var email = (configuration["Admin:Email"] ?? string.Empty).Trim().ToLowerInvariant();
        var password = configuration["Admin:Password"] ?? string.Empty;
        var phoneRaw = (configuration["Admin:Phone"] ?? string.Empty).Trim();
        var fullName = (configuration["Admin:FullName"] ?? string.Empty).Trim();

        if (string.IsNullOrWhiteSpace(email) || string.IsNullOrWhiteSpace(password))
        {
            throw new InvalidOperationException(
                "There is no admin account in the database and no bootstrap data. " +
                "Set the environment variables Admin__Email and Admin__Password on the server (Admin__Phone is optional), " +
                "then start the app. The first login asks you to change the password, and after that you can remove Admin__Password from the environment.");
        }

        if (!email.Contains('@') || email.StartsWith('@') || email.EndsWith('@'))
            throw new InvalidOperationException("Admin__Email is not a valid email address.");

        if (password.Length < 12)
            throw new InvalidOperationException("Admin__Password must be at least 12 characters.");

        if (WeakBootstrapPasswords.Contains(password.ToLowerInvariant()) || password.Equals(email, StringComparison.OrdinalIgnoreCase))
            throw new InvalidOperationException("Admin__Password is weak or equal to the email. Choose a strong password (12+ characters with letters, digits and symbols).");

        string? phone = null;
        if (!string.IsNullOrWhiteSpace(phoneRaw))
        {
            var normalized = PhoneNumber.Normalize(phoneRaw);
            if (!PhoneNumber.IsValid(normalized))
                throw new InvalidOperationException("Admin__Phone is not a valid phone number.");

            phone = normalized;
        }

        var admin = new AppUser
        {
            Id = Guid.NewGuid(),
            UserName = email,
            Email = email,
            PhoneNumber = phone,
            FullName = string.IsNullOrWhiteSpace(fullName) ? "Zabbat Admin" : fullName,
            IsPhoneVerified = true,
            EmailConfirmed = true,
            // The password from the environment is for bootstrap only: the first login has to change it
            MustChangePassword = true
        };

        var created = await users.CreateAsync(admin, password);
        if (!created.Succeeded)
            throw new InvalidOperationException(
                "Could not create the admin account: " + string.Join(" | ", created.Errors.Select(e => e.Description)));

        await users.AddToRoleAsync(admin, AppRoles.Admin);

        // We log that the account was seeded, without the email or the password
        logger.LogInformation("Seeded the first admin account from Admin__Email. A password change is required at first login.");
    }

    /// <summary>Passwords rejected for bootstrap even if long enough.</summary>
    private static readonly HashSet<string> WeakBootstrapPasswords = new(StringComparer.OrdinalIgnoreCase)
    {
        "123456", "123456789012", "1234567890", "password", "password1234", "passw0rd1234",
        "admin", "admin123", "admin1234", "administrator", "qwerty123456", "111111111111",
        "letmein1234", "welcome1234", "changeme1234", "zabbat123456", "zabbatcompany"
    };

    private static async Task SeedTradesAsync(AppDbContext db, ILogger logger, CancellationToken ct)
    {
        if (await db.Trades.AnyAsync(ct)) return;

        var trades = new List<Trade>
        {
            new() { Name = "Electrical", IconKey = "bolt", SortOrder = 1, Description = "Electrical work and wiring" },
            new() { Name = "Plumbing", IconKey = "water", SortOrder = 2, Description = "Water leaks, pipes and sanitary fittings" },
            new() { Name = "Carpentry", IconKey = "carpenter", SortOrder = 3, Description = "Doors, windows and furniture" },
            new() { Name = "Air conditioning", IconKey = "ac", SortOrder = 4, Description = "Air conditioner installation and maintenance" }
        };

        await db.Trades.AddRangeAsync(trades, ct);
        await db.SaveChangesAsync(ct);
        logger.LogInformation("Seeded {Count} trades", trades.Count);
    }

    private static async Task SeedSettingsAsync(AppDbContext db, ILogger logger, CancellationToken ct)
    {
        if (await db.Settings.AnyAsync(ct)) return;

        await db.Settings.AddAsync(new AppSetting
        {
            VisitFeeAmount = 100m,
            VisitFeeMode = VisitFeeMode.AddedOnTop,
            VisitFeeNote = "رسوم الزيارة والكشف 100 جنيه، وبتتضاف على سعر التصليح.",
            Currency = "EGP"
        }, ct);

        await db.SaveChangesAsync(ct);
        logger.LogInformation("Seeded default settings (visit fee 100 EGP).");
    }
}
