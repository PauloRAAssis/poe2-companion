using System.Collections.Concurrent;
using System.Net;
using System.Net.Http.Headers;
using System.Text.Json;
using Poe2Companion.Application;
using Poe2Companion.Domain;
namespace Poe2Companion.Infrastructure;

// Documented economy endpoints only: https://poe.ninja/docs/api
public class NinjaCache
{
    public record Entry(string Body, EntityTagHeaderValue? ETag, DateTimeOffset At);
    public ConcurrentDictionary<string, Entry> Items { get; } = new();
}

public class PoeNinjaClient(HttpClient http, NinjaCache cache) : IMarketSource
{
    static readonly TimeSpan Ttl = TimeSpan.FromMinutes(5);

    public async Task<IReadOnlyList<League>> GetLeaguesAsync(CancellationToken ct)
    {
        var (body, _) = await GetAsync("poe2/api/economy/leagues", ct);
        using var doc = JsonDocument.Parse(body);
        return doc.RootElement.EnumerateArray()
            .Select(l => new League(l.GetProperty("id").GetString()!, l.GetProperty("name").GetString()!))
            .ToList();
    }

    public async Task<MarketOverview> GetOverviewAsync(string league, string category, CancellationToken ct)
    {
        var url = "poe2/api/economy/exchange/current/overview?league=" +
                  $"{Uri.EscapeDataString(league)}&type={Uri.EscapeDataString(category)}";
        var (body, at) = await GetAsync(url, ct);
        return Parse(body, league, category, at);
    }

    static MarketOverview Parse(string body, string league, string category, DateTimeOffset at)
    {
        using var doc = JsonDocument.Parse(body);
        var root = doc.RootElement;
        var core = root.GetProperty("core");
        var primary = core.GetProperty("primary").GetString()!;

        var names = new Dictionary<string, string>();
        var icons = new Dictionary<string, string>();
        foreach (var parent in new[] { core, root })
            if (parent.TryGetProperty("items", out var items))
                foreach (var i in items.EnumerateArray())
                {
                    var key = i.GetProperty("id").ToString();
                    names[key] = i.GetProperty("name").GetString()!;
                    if (Icon(i) is { } url) icons[key] = url;
                }

        var quotes = new List<CurrencyQuote>();
        foreach (var line in root.GetProperty("lines").EnumerateArray())
        {
            var id = line.GetProperty("id").ToString();
            var value = Number(line, "primaryValue");
            if (value is null) continue;
            var change = line.TryGetProperty("sparkline", out var s) ? Number(s, "totalChange") : null;
            quotes.Add(new(id, names.GetValueOrDefault(id, id), value.Value, Number(line, "volumePrimaryValue"), change, icons.GetValueOrDefault(id)));
        }
        if (category == "Currency" && quotes.All(q => q.Id != primary))
            quotes.Insert(0, new(primary, names.GetValueOrDefault(primary, primary), 1m, null, null, icons.GetValueOrDefault(primary)));

        return new(league, category, primary, at, quotes);
    }

    // Relative artwork paths are served by GGG's CDN, not by poe.ninja.
    static string? Icon(JsonElement item)
    {
        foreach (var field in new[] { "image", "icon" })
            if (item.TryGetProperty(field, out var v) && v.ValueKind == JsonValueKind.String
                && v.GetString() is { Length: > 0 } path)
                return path.StartsWith('/') ? "https://web.poecdn.com" + path : path;
        return null;
    }

    static decimal? Number(JsonElement e, string name) =>
        e.ValueKind == JsonValueKind.Object && e.TryGetProperty(name, out var v)
        && v.ValueKind == JsonValueKind.Number ? v.GetDecimal() : null;

    async Task<(string, DateTimeOffset)> GetAsync(string url, CancellationToken ct)
    {
        cache.Items.TryGetValue(url, out var old);
        if (old is not null && DateTimeOffset.UtcNow - old.At < Ttl) return (old.Body, old.At);

        using var req = new HttpRequestMessage(HttpMethod.Get, url);
        if (old?.ETag is not null) req.Headers.IfNoneMatch.Add(old.ETag);
        using var res = await http.SendAsync(req, ct);

        NinjaCache.Entry entry;
        if (res.StatusCode == HttpStatusCode.NotModified && old is not null)
            entry = old with { At = DateTimeOffset.UtcNow };
        else
        {
            res.EnsureSuccessStatusCode();
            entry = new(await res.Content.ReadAsStringAsync(ct), res.Headers.ETag, DateTimeOffset.UtcNow);
        }
        cache.Items[url] = entry;
        return (entry.Body, entry.At);
    }
}
