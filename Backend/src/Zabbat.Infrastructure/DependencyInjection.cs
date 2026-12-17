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
        // One database, one provider: Postgres. The connection string comes from the environment
        // (ConnectionStrings__Postgres), and a missing one stops the app at startup rather than at the first query.
        var connectionString = configuration.GetConnectionString("Postgres");

        if (string.IsNullOrWhiteSpace(connectionString))
        {
            throw new InvalidOperationException(
                "ConnectionStrings:Postgres is empty. Set it in the environment (ConnectionStrings__Postgres).");
        }

        services.AddDbContext<AppDbContext>(options => options.UseNpgsql(connectionString));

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
