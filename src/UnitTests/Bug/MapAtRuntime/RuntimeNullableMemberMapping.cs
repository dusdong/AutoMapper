namespace AutoMapper.UnitTests.Bug;

public class RuntimeNullableMemberMapping
{
    class Source
    {
        public string Text { get; set; }
    }

    class Destination
    {
        public int? Number { get; set; }
    }

    [Theory]
    [InlineData("1", 1, null, null)]
    [InlineData(null, null, "1", 1)]
    public void Maps_both_values_with_one_runtime_member_plan(string first, int? firstNumber, string second, int? secondNumber)
    {
        var configuration = new MapperConfiguration(cfg => cfg.CreateMap<Source, Destination>()
            .ForMember(d => d.Number, options =>
            {
                options.MapFrom(s => s.Text.ExtractInt());
                options.MapAtRuntime();
            }));
        var mapper = configuration.CreateMapper();

        var firstDestination = mapper.Map<Destination>(new Source { Text = first });
        var secondDestination = mapper.Map<Destination>(new Source { Text = second });

        firstDestination.ShouldNotBeNull();
        secondDestination.ShouldNotBeNull();
        firstDestination.Number.ShouldBe(firstNumber);
        secondDestination.Number.ShouldBe(secondNumber);
    }
}

static class RuntimeNullableMemberExtensions
{
    public static int ExtractInt(this string text) => int.Parse(text);
}
