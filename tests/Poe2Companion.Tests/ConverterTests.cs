using Poe2Companion.Application;
using Xunit;

public class ConverterTests
{
    // Valores arbitrários de teste, não são cotações.
    [Fact] public void Converts() => Assert.Equal(20m, CurrencyConverter.Convert(2, 100, 10));
    [Fact] public void RejectsZero() => Assert.Throws<ArgumentOutOfRangeException>(() => CurrencyConverter.Convert(1, 1, 0));
    [Fact] public void RejectsNegative() => Assert.Throws<ArgumentOutOfRangeException>(() => CurrencyConverter.Convert(-1, 1, 1));
}
