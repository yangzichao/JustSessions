enum ModelPriceList {
    static let checkedOn = "2026-12-28"

    private static let prices: [String: ModelPrice] =
        ClaudeModelPrices.prices
        .merging(OpenAIModelPrices.prices) { claude, _ in claude }
        .merging(GeminiModelPrices.prices) { listed, _ in listed }

    static func price(ofModelNamed name: String) -> ModelPrice? { prices[name] }
}
