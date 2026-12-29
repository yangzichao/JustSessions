/// OpenAI's rate card for Codex lists each model at 25 credits for a dollar of its API price, without a charge of its own
/// for cache writes or a surcharge for long prompts.
enum CodexCreditRates {
    private static let creditsForADollar: Double = 25
    private static let listedModels: Set<String> = [
        "gpt-6.3-astra", "gpt-6.2-astra", "gpt-6-astra", "gpt-6.2-sol", "gpt-6.1-sol", "gpt-6-sol", "gpt-6.1-terra", "gpt-6-luna",
        "gpt-5.6-sol", "gpt-5.6-terra", "gpt-5.6-luna",
    ]

    static func credits(for tokens: TokenCounts, modelName: String, speed: UsagePricingConditions.Speed) -> Double? {
        guard listedModels.contains(modelName), let price = ModelPriceList.price(ofModelNamed: modelName) else { return nil }
        let dollars =
            Double(tokens.uncachedInput + tokens.allCacheWrites) * price.uncachedInput
            + Double(tokens.cacheRead) * price.cacheRead + Double(tokens.output) * price.output
        return dollars / 1_000_000 * creditsForADollar * price.speedMultiplier(speed)
    }
}
