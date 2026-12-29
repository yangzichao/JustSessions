/// https://developers.openai.com/api/docs/pricing
/// The models Codex no longer offers are at the prices they were last listed with.
enum OpenAIModelPrices {
    static let prices: [String: ModelPrice] = [
        "gpt-6.3-astra": price(8, cacheRead: 0.40, output: 40),
        "gpt-6.2-astra": price(8, cacheRead: 0.40, output: 40, ultrafast: 3),
        "gpt-6-astra": price(10, cacheRead: 1, output: 50, ultrafast: 6),
        "gpt-6.2-sol": price(2, cacheRead: 0.10, output: 10, ultrafast: 3),
        "gpt-6.1-sol": price(2, cacheRead: 0.10, output: 10, ultrafast: 6),
        "gpt-6-sol": price(2, cacheRead: 0.20, output: 10),
        "gpt-6.1-terra": price(1, cacheRead: 0.05, output: 5),
        "gpt-6-luna": price(0.10, cacheRead: 0.01, output: 0.50),
        "gpt-5.6-sol": price(5, cacheRead: 0.50, output: 30),
        "gpt-5.6-terra": price(2, cacheRead: 0.20, output: 12),
        "gpt-5.6-luna": price(0.20, cacheRead: 0.02, output: 1.20),
        "gpt-5.5": priceWithoutCacheWrites(5, cacheRead: 0.50, output: 30, longContext: longContext, fast: 2.5),
        "gpt-5.4": priceWithoutCacheWrites(2.50, cacheRead: 0.25, output: 15, longContext: longContext),
        "gpt-5.4-mini": priceWithoutCacheWrites(0.75, cacheRead: 0.075, output: 4.50),
        "gpt-5.4-nano": priceWithoutCacheWrites(0.20, cacheRead: 0.02, output: 1.25, fast: 1),
        "gpt-5.3-codex": priceWithoutCacheWrites(1.75, cacheRead: 0.175, output: 14),
        "gpt-5.2": priceWithoutCacheWrites(1.75, cacheRead: 0.175, output: 14),
        "gpt-5.2-codex": priceWithoutCacheWrites(1.75, cacheRead: 0.175, output: 14),
        "gpt-5.1": priceWithoutCacheWrites(1.25, cacheRead: 0.125, output: 10),
        "gpt-5.1-codex": priceWithoutCacheWrites(1.25, cacheRead: 0.125, output: 10),
        "gpt-5.1-codex-max": priceWithoutCacheWrites(1.25, cacheRead: 0.125, output: 10),
        "gpt-5.1-codex-mini": priceWithoutCacheWrites(0.25, cacheRead: 0.025, output: 2),
        "gpt-5": priceWithoutCacheWrites(1.25, cacheRead: 0.125, output: 10),
        "gpt-5-codex": priceWithoutCacheWrites(1.25, cacheRead: 0.125, output: 10),
        "gpt-5-mini": priceWithoutCacheWrites(0.25, cacheRead: 0.025, output: 2),
        "gpt-5-nano": priceWithoutCacheWrites(0.05, cacheRead: 0.005, output: 0.40),
    ]

    private static let longContext = ModelPrice.LongContext(startsAbove: .upTo272K, promptMultiplier: 2, outputMultiplier: 1.5)

    private static func price(_ input: Double, cacheRead: Double, output: Double, ultrafast: Double = 1) -> ModelPrice {
        ModelPrice(
            uncachedInput: input, cacheRead: cacheRead, cacheWrite: input * 1.25, longLivedCacheWrite: input * 2.5, output: output,
            longContext: longContext, fastMultiplier: 2, ultrafastMultiplier: ultrafast)
    }

    private static func priceWithoutCacheWrites(
        _ input: Double, cacheRead: Double, output: Double, longContext: ModelPrice.LongContext? = nil, fast: Double = 2
    ) -> ModelPrice {
        ModelPrice(
            uncachedInput: input, cacheRead: cacheRead, cacheWrite: input, longLivedCacheWrite: input, output: output,
            longContext: longContext, fastMultiplier: fast)
    }
}
