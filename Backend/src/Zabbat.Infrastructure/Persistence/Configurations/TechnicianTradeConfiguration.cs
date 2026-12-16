using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Zabbat.Domain.Entities;

namespace Zabbat.Infrastructure.Persistence.Configurations;

public class TechnicianTradeConfiguration : IEntityTypeConfiguration<TechnicianTrade>
{
    public void Configure(EntityTypeBuilder<TechnicianTrade> b)
    {
        b.ToTable("TechnicianTrades");
        b.HasOne(x => x.Technician)
            .WithMany(x => x.Trades)
            .HasForeignKey(x => x.TechnicianProfileId)
            .OnDelete(DeleteBehavior.Cascade);
        b.HasOne(x => x.Trade)
            .WithMany(x => x.Technicians)
            .HasForeignKey(x => x.TradeId)
            .OnDelete(DeleteBehavior.Restrict);
        b.HasIndex(x => new { x.TechnicianProfileId, x.TradeId }).IsUnique();
    }
}
