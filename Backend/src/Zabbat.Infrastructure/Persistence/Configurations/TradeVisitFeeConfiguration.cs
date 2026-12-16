using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Zabbat.Domain.Entities;

namespace Zabbat.Infrastructure.Persistence.Configurations;

public class TradeVisitFeeConfiguration : IEntityTypeConfiguration<TradeVisitFee>
{
    public void Configure(EntityTypeBuilder<TradeVisitFee> b)
    {
        b.ToTable("TradeVisitFees");
        b.Property(x => x.Amount).HasPrecision(18, 2);

        b.HasIndex(x => x.TradeId).IsUnique();

        b.HasOne(x => x.Trade)
            .WithMany()
            .HasForeignKey(x => x.TradeId)
            .OnDelete(DeleteBehavior.Cascade);
    }
}
