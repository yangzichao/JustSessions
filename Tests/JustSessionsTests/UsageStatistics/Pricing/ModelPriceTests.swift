import Testing

@testable import JustSessions

struct ModelPriceTests {
    private static let million = TokenCounts(
        uncachedInput: 1_000_000, cacheRead: 1_000_000, cacheWrite: 1_000_000, longLivedCacheWrite: 1_000_000, output: 1_000_000)

    @Test func everyKindOfTokenHasItsOwnPrice() {
        let price = ModelPrice(uncachedInput: 1, cacheRead: 2, cacheWrite: 4, longLivedCacheWrite: 8, output: 16, webSearch: 0.01)

        #expect(price.cost(of: Self.million, webSearchCount: 100, under: UsagePricingConditions(promptSize: .upTo100K)) == 32)
    }

    @Test func longPromptsFastModeAndUSOnlyInferenceCostMore() {
        let price = ModelPrice(
            uncachedInput: 1, cacheRead: 1, cacheWrite: 1, longLivedCacheWrite: 1, output: 10,
            longContext: .init(startsAbove: .upTo200K, promptMultiplier: 2, outputMultiplier: 1.5), fastMultiplier: 2,
            usOnlyMultiplier: 1.1)
        func cost(_ conditions: UsagePricingConditions) -> Double { price.cost(of: Self.million, webSearchCount: 0, under: conditions) }

        #expect(cost(UsagePricingConditions(promptSize: .upTo200K)) == 14)
        #expect(cost(UsagePricingConditions(promptSize: .upTo272K)) == 23)
        #expect(cost(UsagePricingConditions(promptSize: .upTo100K, speed: .fast)) == 28)
        #expect(abs(cost(UsagePricingConditions(promptSize: .upTo100K, runsOnlyInTheUS: true)) - 15.4) < 1e-9)
    }

    @Test(arguments: [
        ("claude-haiku-4-5-20251001", "claude-haiku-4-5"), ("claude-opus-5-6[1m]", "claude-opus-5-6"),
        ("us.anthropic.claude-opus-4-5-20251101-v1:0", "claude-opus-4-5"), ("anthropic/claude-opus-5.6", "claude-opus-5-6"),
        ("openai/gpt-6.2-sol", "gpt-6.2-sol"), ("Gemini 3.1 Pro (High)", "gemini-3.1-pro"),
    ])
    func aModelHasOneNameHoweverItIsWritten(written: String, name: String) {
        #expect(UsageModelName.canonical(written) == name)
    }

    @Test func anUnlistedModelHasNoPrice() {
        #expect(ModelPriceList.bundled.price(ofModelNamed: "my-local-model") == nil)
        #expect(ModelPriceList.bundled.price(ofModelNamed: "claude-opus-5-6") != nil)
    }

    @Test func pricingConditionsAreTheSameWhenReadFromTheLedger() {
        for promptSize in [UsagePricingConditions.PromptSize.upTo100K, .upTo200K, .upTo272K, .over272K] {
            for speed in [UsagePricingConditions.Speed.standard, .fast, .ultrafast] {
                for flags in [(false, false), (true, false), (false, true), (true, true)] {
                    let conditions = UsagePricingConditions(
                        promptSize: promptSize, speed: speed, runsOnlyInTheUS: flags.0, costIsRecorded: flags.1)
                    #expect(UsagePricingConditions(ledgerValue: conditions.ledgerValue) == conditions)
                }
            }
        }
    }

    @Test func codexCreditsAre25ForADollarOfTheApiPrice() throws {
        let price = try #require(ModelPriceList.bundled.price(ofModelNamed: "gpt-6.2-sol"))
        let tokens = TokenCounts(uncachedInput: 1_000_000, cacheRead: 1_000_000, output: 1_000_000)
        let credits = 25 * (price.uncachedInput + price.cacheRead + price.output)

        #expect(CodexCreditRates.credits(for: tokens, modelName: "gpt-6.2-sol", price: price, speed: .standard) == credits)
        #expect(
            CodexCreditRates.credits(for: tokens, modelName: "gpt-6.2-sol", price: price, speed: .fast) == credits * price.fastMultiplier)
        #expect(CodexCreditRates.credits(for: tokens, modelName: "my-local-model", price: price, speed: .standard) == nil)
    }
}
