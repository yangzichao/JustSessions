/// https://platform.claude.com/docs/en/about-claude/pricing
enum ClaudeModelPrices {
    static let usOnlyMultiplier = 1.1
    static let webSearch = 0.01

    static let prices: [String: ModelPrice] = [
        "claude-fable-5-2": price(8, cacheRead: 0.20, output: 40, fast: 2),
        "claude-mythos-5-2": price(8, cacheRead: 0.20, output: 40, fast: 2),
        "claude-fable-5-1": price(10, cacheRead: 0.25, output: 50),
        "claude-mythos-5-1": price(10, cacheRead: 0.25, output: 50),
        "claude-fable-5": price(10, cacheRead: 1, output: 50),
        "claude-mythos-5": price(10, cacheRead: 1, output: 50),
        "claude-opus-5-6": price(4, cacheRead: 0.20, output: 20, fast: 2),
        "claude-opus-5-5": price(4, cacheRead: 0.20, output: 20, fast: 2),
        "claude-opus-5": price(5, cacheRead: 0.50, output: 25, fast: 2),
        "claude-opus-4-8": price(5, cacheRead: 0.50, output: 25),
        "claude-opus-4-7": price(5, cacheRead: 0.50, output: 25),
        "claude-opus-4-6": price(5, cacheRead: 0.50, output: 25),
        "claude-opus-4-5": price(5, cacheRead: 0.50, output: 25, usOnly: 1),
        "claude-opus-4-1": price(15, cacheRead: 1.50, output: 75, usOnly: 1),
        "claude-opus-4": price(15, cacheRead: 1.50, output: 75, usOnly: 1),
        "claude-sonnet-5-6": price(2, cacheRead: 0.10, output: 10),
        "claude-sonnet-5-5": price(2, cacheRead: 0.10, output: 10),
        "claude-sonnet-5": price(2, cacheRead: 0.20, output: 10),
        "claude-sonnet-4-6": price(3, cacheRead: 0.30, output: 15),
        "claude-sonnet-4-5": price(3, cacheRead: 0.30, output: 15, usOnly: 1),
        "claude-sonnet-4": price(3, cacheRead: 0.30, output: 15, usOnly: 1),
        "claude-haiku-5-5": price(
            0.10, cacheRead: 0.01, output: 0.50,
            longContext: .init(startsAbove: .upTo100K, promptMultiplier: 5, outputMultiplier: 5)),
        "claude-haiku-4-5": price(1, cacheRead: 0.10, output: 5, usOnly: 1),
    ]

    private static func price(
        _ input: Double, cacheRead: Double, output: Double, longContext: ModelPrice.LongContext? = nil, fast: Double = 1,
        usOnly: Double = usOnlyMultiplier
    ) -> ModelPrice {
        ModelPrice(
            uncachedInput: input, cacheRead: cacheRead, cacheWrite: input * 1.25, longLivedCacheWrite: input * 2, output: output,
            longContext: longContext, fastMultiplier: fast, usOnlyMultiplier: usOnly, webSearch: webSearch)
    }
}
