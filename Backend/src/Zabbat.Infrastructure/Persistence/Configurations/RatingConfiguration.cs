using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Zabbat.Domain.Entities;

namespace Zabbat.Infrastructure.Persistence.Configurations;

public class RatingConfiguration : IEntityTypeConfiguration<Rating>
{
    public void Configure(EntityTypeBuilder<Rating> b)
    {
        b.ToTable("Ratings");
        b.Property(x => x.Comment).HasMaxLength(1000);
        b.HasOne(x => x.ServiceRequest)
            .WithOne(x => x.Rating)
            .HasForeignKey<Rating>(x => x.ServiceRequestId)
            .OnDelete(DeleteBehavior.Cascade);
        b.HasOne(x => x.Technician)
            .WithMany(x => x.Ratings)
            .HasForeignKey(x => x.TechnicianProfileId)
            .OnDelete(DeleteBehavior.Restrict);
        b.HasOne(x => x.Customer)
            .WithMany()
            .HasForeignKey(x => x.CustomerProfileId)
            .OnDelete(DeleteBehavior.Restrict);
        b.HasIndex(x => x.ServiceRequestId).IsUnique();
        b.HasIndex(x => x.TechnicianProfileId);
    }
}
