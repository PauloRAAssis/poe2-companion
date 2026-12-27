namespace Poe2Companion.Domain;

public record League(string Id, string Name);

public class MarketSnapshot
{
    public long Id { get; set; }
    public string League { get; set; } = "";
    public string Category { get; set; } = "";
    public string CurrencyId { get; set; } = "";
    public string Name { get; set; } = "";
    public decimal PrimaryValue { get; set; }
    public string PrimaryCurrency { get; set; } = "";
    public decimal? Volume { get; set; }
    public DateTimeOffset CollectedAt { get; set; }
}
