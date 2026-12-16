using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using Zabbat.Domain.Entities;

namespace Zabbat.Infrastructure.Persistence.Configurations;

public class AppSettingConfiguration : IEntityTypeConfiguration<AppSetting>
{
    public void Configure(EntityTypeBuilder<AppSetting> b)
    {
        b.ToTable("Settings");
        b.Property(x => x.Id).ValueGeneratedNever();
        b.Property(x => x.Currency).HasMaxLength(10).IsRequired();
        b.Property(x => x.VisitFeeNote).HasMaxLength(500);
        b.Property(x => x.VisitFeeAmount).HasPrecision(18, 2);
        b.Property(x => x.VisitFeeBasis).HasConversion<string>().HasMaxLength(20);
    }
}
