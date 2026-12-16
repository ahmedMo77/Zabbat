using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Zabbat.Domain.Entities;

namespace Zabbat.Infrastructure.Persistence.Configurations;

public class CustomerPhoneConfiguration : IEntityTypeConfiguration<CustomerPhone>
{
    public void Configure(EntityTypeBuilder<CustomerPhone> b)
    {
        b.ToTable("CustomerPhones");
        b.Property(x => x.Phone).HasMaxLength(20).IsRequired();
        b.Property(x => x.Label).HasMaxLength(50);

        // The same number cannot repeat for the same customer
        b.HasIndex(x => new { x.CustomerProfileId, x.Phone }).IsUnique();
    }
}
