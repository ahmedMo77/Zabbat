using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Identity.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore;
using Zabbat.Domain.Entities;
using Zabbat.Infrastructure.Identity;

namespace Zabbat.Infrastructure.Persistence;

/// <summary>
/// The DbContext is now responsible for the DbSets and Identity only.
/// All table configuration lives in Configurations/, one class per entity.
/// </summary>
public class AppDbContext : IdentityDbContext<AppUser, IdentityRole<Guid>, Guid>
{
    public AppDbContext(DbContextOptions<AppDbContext> options) : base(options) { }

    public DbSet<Trade> Trades => Set<Trade>();
    public DbSet<CustomerProfile> Customers => Set<CustomerProfile>();
    public DbSet<CustomerPhone> CustomerPhones => Set<CustomerPhone>();
    public DbSet<CustomerSavedTechnician> CustomerSavedTechnicians => Set<CustomerSavedTechnician>();
    public DbSet<CustomerAddress> CustomerAddresses => Set<CustomerAddress>();
    public DbSet<TechnicianProfile> Technicians => Set<TechnicianProfile>();
    public DbSet<TechnicianTrade> TechnicianTrades => Set<TechnicianTrade>();
    public DbSet<ServiceRequest> ServiceRequests => Set<ServiceRequest>();
    public DbSet<RequestPhoto> RequestPhotos => Set<RequestPhoto>();
    public DbSet<RequestStatusHistory> RequestStatusHistories => Set<RequestStatusHistory>();
    public DbSet<Rating> Ratings => Set<Rating>();
    public DbSet<OtpCode> OtpCodes => Set<OtpCode>();
    public DbSet<AppSetting> Settings => Set<AppSetting>();
    public DbSet<TradeVisitFee> TradeVisitFees => Set<TradeVisitFee>();
    public DbSet<RequestNumberCounter> RequestNumberCounters => Set<RequestNumberCounter>();

    protected override void OnModelCreating(ModelBuilder builder)
    {
        base.OnModelCreating(builder);

        // Automatically discovers every class that implements IEntityTypeConfiguration
        builder.ApplyConfigurationsFromAssembly(typeof(AppDbContext).Assembly);
    }
}
