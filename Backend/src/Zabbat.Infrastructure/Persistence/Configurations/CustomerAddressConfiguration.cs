using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Zabbat.Domain.Entities;

namespace Zabbat.Infrastructure.Persistence.Configurations;

public class CustomerAddressConfiguration : IEntityTypeConfiguration<CustomerAddress>
{
    public void Configure(EntityTypeBuilder<CustomerAddress> b)
    {
        b.ToTable("CustomerAddresses");

        b.Property(x => x.Label).HasMaxLength(50).IsRequired();
        b.Property(x => x.Text).HasMaxLength(300).IsRequired();

        // The list is always read for one customer, newest last
        b.HasIndex(x => new { x.CustomerProfileId, x.CreatedAt });

        // No orphans: the address disappears with the customer
        b.HasOne(x => x.Customer)
            .WithMany()
            .HasForeignKey(x => x.CustomerProfileId)
            .OnDelete(DeleteBehavior.Cascade);
    }
}
