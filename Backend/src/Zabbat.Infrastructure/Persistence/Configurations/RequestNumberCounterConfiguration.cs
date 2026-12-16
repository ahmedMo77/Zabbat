using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Zabbat.Domain.Entities;

namespace Zabbat.Infrastructure.Persistence.Configurations;

public class RequestNumberCounterConfiguration : IEntityTypeConfiguration<RequestNumberCounter>
{
    public void Configure(EntityTypeBuilder<RequestNumberCounter> b)
    {
        b.ToTable("RequestNumberCounters");
        b.HasKey(x => x.Day);
        b.Property(x => x.Day).HasMaxLength(8).IsRequired();
        b.Property(x => x.LastNumber).IsRequired();
    }
}
