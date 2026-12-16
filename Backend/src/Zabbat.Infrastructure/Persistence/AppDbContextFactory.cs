using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Design;

namespace Zabbat.Infrastructure.Persistence;

/// <summary>
/// Used by the EF tools when creating migrations (`dotnet ef`). The default is Postgres because it is the production provider,
/// and you can force SQLite with DATABASE_PROVIDER=Sqlite.
/// </summary>
public class AppDbContextFactory : IDesignTimeDbContextFactory<AppDbContext>
{
    public AppDbContext CreateDbContext(string[] args)
    {
        var provider = Environment.GetEnvironmentVariable("DATABASE_PROVIDER") ?? "Postgres";
        var builder = new DbContextOptionsBuilder<AppDbContext>();

        if (provider.Equals("Sqlite", StringComparison.OrdinalIgnoreCase))
        {
            builder.UseSqlite("Data Source=zabbat.design.db");
        }
        else
        {
            // No password in the source: the real one comes from the environment, and the fallback is a
            // local placeholder that only works if your own Postgres accepts it.
            var connectionString =
                Environment.GetEnvironmentVariable("ConnectionStrings__Postgres")
                ?? "Host=localhost;Port=5432;Database=zabbat;Username=postgres;Password=CHANGE_ME";

            builder.UseNpgsql(connectionString);
        }

        return new AppDbContext(builder.Options);
    }
}
