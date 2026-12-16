using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Zabbat.Domain.Entities;

namespace Zabbat.Infrastructure.Persistence.Configurations;

public class CustomerProfileConfiguration : IEntityTypeConfiguration<CustomerProfile>
{
    public void Configure(EntityTypeBuilder<CustomerProfile> b)
    {
        b.ToTable("Customers");
        b.Property(x => x.FullName).HasMaxLength(150).IsRequired();
        b.Property(x => x.Email).HasMaxLength(200).IsRequired();
        b.Property(x => x.NationalId).HasMaxLength(20);
        b.Property(x => x.DefaultAddress).HasMaxLength(500);
        b.Property(x => x.BlockReason).HasMaxLength(500);
        b.HasIndex(x => x.UserId).IsUnique();
        b.HasMany(x => x.Phones)
            .WithOne(p => p.Customer)
            .HasForeignKey(p => p.CustomerProfileId)
            .OnDelete(DeleteBehavior.Cascade);
    }
}
