using Microsoft.Extensions.DependencyInjection;
using Zabbat.Application.Features.Auth.Interfaces;
using Zabbat.Application.Features.AdminSecurity.Interfaces;
using Zabbat.Application.Features.AdminSecurity.Services;
using Zabbat.Application.Features.Auth.Services;
using Zabbat.Application.Features.Customers.Interfaces;
using Zabbat.Application.Features.Customers.Services;
using Zabbat.Application.Features.Dashboard.Interfaces;
using Zabbat.Application.Features.Dashboard.Services;
using Zabbat.Application.Features.Requests.Interfaces;
using Zabbat.Application.Features.Requests.Services;
using Zabbat.Application.Features.Settings.Interfaces;
using Zabbat.Application.Features.Settings.Services;
using Zabbat.Application.Features.Technicians.Interfaces;
using Zabbat.Application.Features.Technicians.Services;
using Zabbat.Application.Features.Trades.Interfaces;
using Zabbat.Application.Features.Trades.Services;

namespace Zabbat.Application;

public static class DependencyInjection
{
    /// <summary>Registers all the business services. Every service has an interface, and the controllers depend on the interfaces only.</summary>
    public static IServiceCollection AddApplication(this IServiceCollection services)
    {
        // Auth
        services.AddScoped<IOtpService, OtpService>();
        services.AddScoped<IAuthUserResolver, AuthUserResolver>();
        services.AddScoped<IAuthSessionFactory, AuthSessionFactory>();
        services.AddScoped<IRegistrationService, RegistrationService>();
        services.AddScoped<IAuthenticationService, AuthenticationService>();
        services.AddScoped<IPasswordResetService, PasswordResetService>();
        services.AddScoped<IPasswordChangeService, PasswordChangeService>();

        // Admin security
        services.AddScoped<IAdminPasswordResetService, AdminPasswordResetService>();

        // Trades
        services.AddScoped<ITradeQueryService, TradeQueryService>();
        services.AddScoped<ITradeManagementService, TradeManagementService>();

        // Technicians
        services.AddScoped<ITechnicianContext, TechnicianContext>();
        services.AddScoped<ITechnicianQueryService, TechnicianQueryService>();
        services.AddScoped<ITechnicianManagementService, TechnicianManagementService>();
        services.AddScoped<ITechnicianSummaryService, TechnicianSummaryService>();

        // Customers
        services.AddScoped<ICustomerContext, CustomerContext>();
        services.AddScoped<ICustomerQueryService, CustomerQueryService>();
        services.AddScoped<ICustomerManagementService, CustomerManagementService>();
        services.AddScoped<ICustomerProfileService, CustomerProfileService>();
        services.AddScoped<ICustomerContactChangeService, CustomerContactChangeService>();
        services.AddScoped<ICustomerPhoneService, CustomerPhoneService>();
        services.AddScoped<ICustomerSavedTechnicianService, CustomerSavedTechnicianService>();
        services.AddScoped<ICustomerAddressService, CustomerAddressService>();

        // Requests
        services.AddScoped<IRequestStatusService, RequestStatusService>();
        services.AddScoped<IRequestDtoFactory, RequestDtoFactory>();
        services.AddScoped<IRequestAccessGuard, RequestAccessGuard>();
        services.AddScoped<IRequestCreationService, RequestCreationService>();
        services.AddScoped<IRequestQueryService, RequestQueryService>();
        services.AddScoped<IRequestCancellationService, RequestCancellationService>();
        services.AddScoped<IRequestAssignmentService, RequestAssignmentService>();
        services.AddScoped<ITechnicianJobService, TechnicianJobService>();
        services.AddScoped<ICustomerApprovalService, CustomerApprovalService>();
        services.AddScoped<IDisputeResolutionService, DisputeResolutionService>();
        services.AddScoped<IAdminReconciliationService, AdminReconciliationService>();

        // Settings
        services.AddScoped<ISettingsAccessor, SettingsAccessor>();
        services.AddScoped<IVisitFeeService, VisitFeeService>();
        services.AddScoped<ISettingsQueryService, SettingsQueryService>();
        services.AddScoped<ISettingsManagementService, SettingsManagementService>();

        // Dashboard
        services.AddScoped<IDashboardService, DashboardService>();

        return services;
    }
}
