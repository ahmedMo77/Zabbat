using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Zabbat.Domain.Entities;

namespace Zabbat.Infrastructure.Persistence.Configurations;

public class CustomerSavedTechnicianConfiguration : IEntityTypeConfiguration<CustomerSavedTechnician>
{
    public void Configure(EntityTypeBuilder<CustomerSavedTechnician> b)
    {
        b.ToTable("CustomerSavedTechnicians");

        // One row per customer and technician, so saving twice cannot create a duplicate
        b.HasIndex(x => new { x.CustomerProfileId, x.TechnicianProfileId }).IsUnique();

        // No orphans: the row disappears with the customer or with the technician
        b.HasOne(x => x.Customer)
            .WithMany()
            .HasForeignKey(x => x.CustomerProfileId)
            .OnDelete(DeleteBehavior.Cascade);

        b.HasOne(x => x.Technician)
            .WithMany()
            .HasForeignKey(x => x.TechnicianProfileId)
            .OnDelete(DeleteBehavior.Cascade);
    }
}
