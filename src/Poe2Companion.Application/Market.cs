using Poe2Companion.Domain;
namespace Poe2Companion.Application;

public record CurrencyQuote(string Id, string Name, decimal Value, decimal? Volume, decimal? ChangePercent, string? Icon = null);
public record MarketOverview(string League, string Category, string PrimaryCurrency,
    DateTimeOffset FetchedAt, IReadOnlyList<CurrencyQuote> Quotes);

public interface IMarketSource
{
    Task<IReadOnlyList<League>> GetLeaguesAsync(CancellationToken ct);
    Task<MarketOverview> GetOverviewAsync(string league, string category, CancellationToken ct);
}

public static class CurrencyConverter
{
    /// Both values must be expressed in the same reference currency.
    public static decimal Convert(decimal amount, decimal fromValue, decimal toValue)
    {
        if (amount < 0) throw new ArgumentOutOfRangeException(nameof(amount));
        if (fromValue <= 0 || toValue <= 0) throw new ArgumentOutOfRangeException(nameof(toValue), "Cotação indisponível.");
        return amount * fromValue / toValue;
    }
}
