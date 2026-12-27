using Microsoft.EntityFrameworkCore;
using Poe2Companion.Application;
using Poe2Companion.Domain;
using Poe2Companion.Infrastructure;

var builder = Host.CreateApplicationBuilder(args);
builder.Services.AddInfrastructure(builder.Configuration);
builder.Services.AddHostedService<MarketCollector>();
builder.Build().Run();

// PoE2 data refreshes about hourly.
class MarketCollector(IServiceScopeFactory scopes, ILogger<MarketCollector> log) : BackgroundService
{
    protected override async Task ExecuteAsync(CancellationToken ct)
    {
        using (var s = scopes.CreateScope())
            await s.ServiceProvider.GetRequiredService<AppDbContext>().Database.MigrateAsync(ct);

        using var timer = new PeriodicTimer(TimeSpan.FromHours(1));
        do
        {
            try
            {
                using var s = scopes.CreateScope();
                var source = s.ServiceProvider.GetRequiredService<IMarketSource>();
                var db = s.ServiceProvider.GetRequiredService<AppDbContext>();
                var league = (await source.GetLeaguesAsync(ct))[0].Id;
                var data = await source.GetOverviewAsync(league, "Currency", ct);
                db.AddRange(data.Quotes.Select(q => new MarketSnapshot
                {
                    League = league, Category = data.Category, CurrencyId = q.Id, Name = q.Name,
                    PrimaryValue = q.Value, PrimaryCurrency = data.PrimaryCurrency,
                    Volume = q.Volume, CollectedAt = data.FetchedAt.ToUniversalTime()
                }));
                await db.SaveChangesAsync(ct);
                log.LogInformation("{Count} cotações salvas ({League})", data.Quotes.Count, league);
            }
            catch (Exception ex) when (!ct.IsCancellationRequested) { log.LogError(ex, "Coleta falhou"); }
        } while (await timer.WaitForNextTickAsync(ct));
    }
}
