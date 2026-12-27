using Poe2Companion.Application;
using Poe2Companion.Infrastructure;

var builder = WebApplication.CreateBuilder(args);
builder.Services.AddInfrastructure(builder.Configuration);
var app = builder.Build();

// Upstream failures become a clear 502, never fake data.
app.Use(async (ctx, next) =>
{
    try { await next(); }
    catch (Exception ex) when (ex is HttpRequestException or TaskCanceledException
                               or System.Text.Json.JsonException or KeyNotFoundException)
    {
        app.Logger.LogError(ex, "Falha na fonte de mercado");
        ctx.Response.StatusCode = 502;
        await ctx.Response.WriteAsJsonAsync(new { error = "Fonte de mercado indisponível ou formato alterado." });
    }
});

app.MapGet("/health", async (AppDbContext db) =>
    Results.Ok(new { api = "ok", database = await db.Database.CanConnectAsync() }));
app.MapGet("/api/leagues", (IMarketSource m, CancellationToken ct) => m.GetLeaguesAsync(ct));
app.MapGet("/api/market", (string league, string? category, IMarketSource m, CancellationToken ct) =>
    m.GetOverviewAsync(league, category ?? "Currency", ct));
app.MapGet("/api/convert", async (string league, string from, string to, decimal amount,
    IMarketSource m, CancellationToken ct) =>
{
    var data = await m.GetOverviewAsync(league, "Currency", ct);
    var a = data.Quotes.FirstOrDefault(q => q.Id == from);
    var b = data.Quotes.FirstOrDefault(q => q.Id == to);
    if (a is null || b is null) return Results.NotFound(new { error = "Moeda não encontrada." });
    if (amount < 0 || a.Value <= 0 || b.Value <= 0) return Results.BadRequest(new { error = "Valor inválido." });
    return Results.Ok(new { result = CurrencyConverter.Convert(amount, a.Value, b.Value), data.FetchedAt });
});
app.Run();
