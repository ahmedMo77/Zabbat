using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Design;

namespace Zabbat.Infrastructure.Persistence;

/// <summary>
/// Used by the EF tools when creating migrations (`dotnet ef`), which need a DbContext without a running host.
/// Postgres is the only provider. No password lives in the source: the real connection string comes from the
/// environment, and the fallback is a local placeholder that only works if your own Postgres accepts it.
/// </summary>
public class AppDbContextFactory : IDesignTimeDbContextFactory<AppDbContext>
{
    public AppDbContext CreateDbContext(string[] args)
    {
        var connectionString =
            Environment.GetEnvironmentVariable("ConnectionStrings__Postgres")
            ?? "Host=localhost;Port=5432;Database=zabbat;Username=postgres;Password=CHANGE_ME";

        var builder = new DbContextOptionsBuilder<AppDbContext>();
        builder.UseNpgsql(connectionString);

        return new AppDbContext(builder.Options);
    }
}
