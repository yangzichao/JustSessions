/// https://ai.google.dev/gemini-api/docs/pricing
enum GeminiModelPrices {
    static let prices: [String: ModelPrice] = [
        "gemini-4-carbon": price(4, cacheRead: 0.20, output: 20),
        "gemini-4-argon": price(4, cacheRead: 0.20, output: 20),
        "gemini-4-neon": price(3, cacheRead: 0.15, output: 15),
        "gemini-4-hydrogen": price(1.50, cacheRead: 0.075, output: 7.50),
        "gemini-helium": price(1.50, cacheRead: 0.075, output: 7.50),
        "gemini-3.8-flash": price(1.50, cacheRead: 0.15, output: 7.50),
        "gemini-3.7-flash": price(1.50, cacheRead: 0.15, output: 7.50),
        "gemini-3.6-flash": price(1.50, cacheRead: 0.15, output: 7.50),
        "gemini-3.5-flash": price(1.50, cacheRead: 0.15, output: 7.50),
        "gemini-3.5-flash-lite": price(0.30, cacheRead: 0.03, output: 2.50),
        "gemini-3.1-pro": price(2, cacheRead: 0.20, output: 12, longContext: longContext),
        "gemini-3.1-pro-preview": price(2, cacheRead: 0.20, output: 12, longContext: longContext),
        "gemini-3.1-flash-lite": price(0.25, cacheRead: 0.025, output: 1.50),
        "gemini-3-flash": price(0.50, cacheRead: 0.05, output: 3),
        "gemini-3-flash-preview": price(0.50, cacheRead: 0.05, output: 3),
        "gemini-2.5-flash": price(0.30, cacheRead: 0.03, output: 2.50),
        "gemini-2.5-flash-lite": price(0.10, cacheRead: 0.01, output: 0.40),
    ]

    private static let longContext = ModelPrice.LongContext(startsAbove: .upTo200K, promptMultiplier: 2, outputMultiplier: 1.5)

    private static func price(
        _ input: Double, cacheRead: Double, output: Double, longContext: ModelPrice.LongContext? = nil
    ) -> ModelPrice {
        ModelPrice(
            uncachedInput: input, cacheRead: cacheRead, cacheWrite: input, longLivedCacheWrite: input, output: output,
            longContext: longContext)
    }
}
