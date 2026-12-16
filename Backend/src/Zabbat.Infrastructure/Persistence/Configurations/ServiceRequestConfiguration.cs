using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Zabbat.Domain.Entities;

namespace Zabbat.Infrastructure.Persistence.Configurations;

public class ServiceRequestConfiguration : IEntityTypeConfiguration<ServiceRequest>
{
    public void Configure(EntityTypeBuilder<ServiceRequest> b)
    {
        b.ToTable("ServiceRequests");
        b.Property(x => x.RequestNumber).HasMaxLength(30).IsRequired();
        b.HasIndex(x => x.RequestNumber).IsUnique();
        b.Property(x => x.Description).HasMaxLength(2000).IsRequired();
        b.Property(x => x.AddressDetails).HasMaxLength(500).IsRequired();
        b.Property(x => x.ContactPhone).HasMaxLength(20).IsRequired();
        b.Property(x => x.VisitFeeNote).HasMaxLength(500);
        b.Property(x => x.TechnicianNote).HasMaxLength(1000);
        b.Property(x => x.RefusalReason).HasMaxLength(1000);
        b.Property(x => x.DisputeReason).HasMaxLength(1000);
        b.Property(x => x.CancellationReason).HasMaxLength(1000);

        // All money columns are decimal(18,2)
        b.Property(x => x.VisitFeeAmount).HasPrecision(18, 2);
        b.Property(x => x.TotalAmount).HasPrecision(18, 2);
        b.Property(x => x.QuotedAmount).HasPrecision(18, 2);
        b.Property(x => x.CollectedAmount).HasPrecision(18, 2);
        b.Property(x => x.ConfirmedAmount).HasPrecision(18, 2);
        b.Property(x => x.ConflictDelta).HasPrecision(18, 2);
        b.Property(x => x.FinalAmount).HasPrecision(18, 2);

        b.Property(x => x.ConflictReason).HasMaxLength(40);
        b.Property(x => x.Resolution).HasMaxLength(20);

        b.Property(x => x.Status).HasConversion<string>().HasMaxLength(30);
        b.Property(x => x.VisitFeeMode).HasConversion<string>().HasMaxLength(30);

        b.HasOne(x => x.Customer)
            .WithMany(x => x.Requests)
            .HasForeignKey(x => x.CustomerProfileId)
            .OnDelete(DeleteBehavior.Restrict);

        b.HasOne(x => x.Technician)
            .WithMany(x => x.Requests)
            .HasForeignKey(x => x.TechnicianProfileId)
            .OnDelete(DeleteBehavior.Restrict);

        b.HasOne(x => x.Trade)
            .WithMany()
            .HasForeignKey(x => x.TradeId)
            .OnDelete(DeleteBehavior.Restrict);

        // Indexes on the columns every query filters and orders by:
        // customer requests, technician jobs, admin filters (status/trade/date range)
        b.HasIndex(x => x.Status);
        b.HasIndex(x => x.CreatedAt);
        b.HasIndex(x => new { x.CustomerProfileId, x.CreatedAt });
        b.HasIndex(x => new { x.TechnicianProfileId, x.CreatedAt });
        b.HasIndex(x => new { x.Status, x.CreatedAt });
    }
}
