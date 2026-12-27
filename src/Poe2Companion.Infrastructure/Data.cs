using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Poe2Companion.Application;
using Poe2Companion.Domain;
namespace Poe2Companion.Infrastructure;

public class AppDbContext(DbContextOptions<AppDbContext> options) : DbContext(options)
{
    public DbSet<MarketSnapshot> MarketSnapshots => Set<MarketSnapshot>();

    protected override void OnModelCreating(ModelBuilder b) => b.Entity<MarketSnapshot>(e =>
    {
        e.Property(x => x.League).HasMaxLength(100);
        e.Property(x => x.Category).HasMaxLength(50);
        e.Property(x => x.CurrencyId).HasMaxLength(150);
        e.Property(x => x.PrimaryValue).HasPrecision(28, 10);
        e.Property(x => x.Volume).HasPrecision(28, 4);
        e.HasIndex(x => new { x.League, x.CurrencyId, x.CollectedAt }).IsUnique();
    });
}

public static class DependencyInjection
{
    public static IServiceCollection AddInfrastructure(this IServiceCollection s, IConfiguration config)
    {
        var agent = config["PoeNinja:UserAgent"];
        if (string.IsNullOrWhiteSpace(agent)) throw new InvalidOperationException("Defina POE_USER_AGENT no .env");
        var db = config.GetConnectionString("Default")
                 ?? throw new InvalidOperationException("Connection string ausente");

        s.AddDbContext<AppDbContext>(o => o.UseNpgsql(db));
        s.AddSingleton<NinjaCache>();
        s.AddHttpClient<IMarketSource, PoeNinjaClient>(c =>
        {
            c.BaseAddress = new Uri("https://poe.ninja/");
            c.Timeout = TimeSpan.FromSeconds(20);
            c.DefaultRequestHeaders.TryAddWithoutValidation("User-Agent", agent);
        });
        return s;
    }
}
