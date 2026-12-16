using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Zabbat.Application.Abstractions.Persistence;
using Zabbat.Application.Abstractions.Security;
using Zabbat.Application.Features.Auth.Interfaces;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Application.Features.Requests.Interfaces;
using Zabbat.Application.Features.Settings.Interfaces;
using Zabbat.Application.Features.Technicians.Interfaces;
using Zabbat.Application.Features.Trades.Interfaces;
using Zabbat.Infrastructure.Identity;
using Zabbat.Infrastructure.Persistence;
using Zabbat.Infrastructure.Repositories;
using Zabbat.Infrastructure.Services;

namespace Zabbat.Infrastructure;

public static class DependencyInjection
{
    public static IServiceCollection AddInfrastructure(this IServiceCollection services, IConfiguration configuration)
    {
        // Postgres is the production database and the default. A deployment that forgets to set
        // Database:Provider still gets Postgres, never a local SQLite file. Local runs and tests say
        // Database:Provider=Sqlite explicitly.
        var provider = configuration["Database:Provider"];

        if (string.IsNullOrWhiteSpace(provider))
        {
            provider = "Postgres";
        }

        var isPostgres = provider.Equals("Postgres", StringComparison.OrdinalIgnoreCase);

        if (!isPostgres && !provider.Equals("Sqlite", StringComparison.OrdinalIgnoreCase))
        {
            throw new InvalidOperationException(
                $"Database:Provider is '{provider}', which this build does not know. Use Postgres or Sqlite.");
        }

        services.AddDbContext<AppDbContext>(options =>
        {
            if (isPostgres)
            {
                var connectionString = configuration.GetConnectionString("Postgres");

                if (string.IsNullOrWhiteSpace(connectionString))
                {
                    throw new InvalidOperationException(
                        "Database:Provider is Postgres but ConnectionStrings:Postgres is empty. " +
                        "Set it in the environment (ConnectionStrings__Postgres).");
                }

                options.UseNpgsql(connectionString);
            }
            else
            {
                options.UseSqlite(configuration.GetConnectionString("Sqlite") ?? "Data Source=zabbat.db");
            }
        });

        services.AddScoped<ITradeRepository, TradeRepository>();
        services.AddScoped<ICustomerRepository, CustomerRepository>();
        services.AddScoped<ICustomerPhoneRepository, CustomerPhoneRepository>();
        services.AddScoped<ICustomerSavedTechnicianRepository, CustomerSavedTechnicianRepository>();
        services.AddScoped<ICustomerAddressRepository, CustomerAddressRepository>();
        services.AddScoped<ITechnicianRepository, TechnicianRepository>();
        services.AddScoped<IServiceRequestRepository, ServiceRequestRepository>();
        services.AddScoped<IRatingRepository, RatingRepository>();
        services.AddScoped<ISettingsRepository, SettingsRepository>();
        services.AddScoped<IOtpRepository, OtpRepository>();
        services.AddScoped<IUnitOfWork, UnitOfWork>();

        services.AddMemoryCache();
        services.AddSingleton<IOtpThrottle, MemoryOtpThrottle>();
        services.AddSingleton<ILoginThrottle, MemoryLoginThrottle>();

        services.AddScoped<IIdentityService, IdentityService>();
        services.AddScoped<ITokenService, JwtTokenService>();

        // OTP delivery channels: each channel registers itself, and the router picks one per purpose from Otp:Delivery
        services.AddHttpClient();
        services.AddScoped<IOtpChannelSender, ConsoleOtpSender>();
        services.AddScoped<IOtpChannelSender, EmailOtpSender>();
        services.AddScoped<IOtpChannelSender, SmtpOtpSender>();
        services.AddScoped<IOtpSender, OtpSenderRouter>();

        return services;
    }
}
