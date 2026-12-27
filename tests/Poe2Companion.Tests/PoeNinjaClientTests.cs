using System.Net;
using Poe2Companion.Infrastructure;
using Xunit;

public class PoeNinjaClientTests
{
    // Respostas sintéticas: testam a leitura, não são cotações.
    class Fake(string body) : HttpMessageHandler
    {
        protected override Task<HttpResponseMessage> SendAsync(HttpRequestMessage r, CancellationToken ct) =>
            Task.FromResult(new HttpResponseMessage(HttpStatusCode.OK) { Content = new StringContent(body) });
    }

    static PoeNinjaClient Client(string body) =>
        new(new HttpClient(new Fake(body)) { BaseAddress = new Uri("https://test.invalid/") }, new NinjaCache());

    const string Sample = """
    {"core":{"primary":"divine","items":[{"id":"divine","name":"Divine Orb"}]},
     "items":[{"id":"x","name":"Item X"}],
     "lines":[{"id":"x","primaryValue":0.5,"volumePrimaryValue":10,"sparkline":{"totalChange":-2.5}}]}
    """;

    [Fact]
    public async Task ReadsNamesValuesAndChange()
    {
        var data = await Client(Sample).GetOverviewAsync("L", "Currency", default);
        var x = data.Quotes.Single(q => q.Id == "x");
        Assert.Equal("Item X", x.Name);
        Assert.Equal(0.5m, x.Value);
        Assert.Equal(-2.5m, x.ChangePercent);
    }

    [Fact]
    public async Task AddsPrimaryCurrencyOnlyToCurrencyCategory()
    {
        var currency = await Client(Sample).GetOverviewAsync("L", "Currency", default);
        var runes = await Client(Sample).GetOverviewAsync("L", "Runes", default);
        Assert.Contains(currency.Quotes, q => q.Id == "divine" && q.Value == 1m);
        Assert.DoesNotContain(runes.Quotes, q => q.Id == "divine");
    }

    [Fact]
    public async Task CompletesRelativeIconPath()
    {
        var body = Sample.Replace("\"name\":\"Item X\"", "\"name\":\"Item X\",\"image\":\"/a.png\"");
        var data = await Client(body).GetOverviewAsync("L", "Currency", default);
        Assert.Equal("https://web.poecdn.com/a.png", data.Quotes.Single(q => q.Id == "x").Icon);
    }

    [Fact]
    public async Task FailsWhenFormatChanges() =>
        await Assert.ThrowsAsync<KeyNotFoundException>(() =>
            Client("""{"core":{"primary":"divine"}}""").GetOverviewAsync("L", "Currency", default));
}
