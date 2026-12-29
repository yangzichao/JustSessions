import Foundation

struct ModelPriceList: Equatable, Sendable {
    let checkedAt: Date
    let prices: [String: ModelPrice]

    func price(ofModelNamed name: String) -> ModelPrice? { prices[name] }

    /// The list checked last decides the models both have.
    func merged(with other: ModelPriceList) -> ModelPriceList {
        let (older, newer) = checkedAt < other.checkedAt ? (self, other) : (other, self)
        return ModelPriceList(checkedAt: newer.checkedAt, prices: older.prices.merging(newer.prices) { _, newest in newest })
    }
}

extension ModelPriceList {
    static let bundled = ModelPriceList(
        checkedAt: DateComponents(
            calendar: Calendar(identifier: .gregorian), timeZone: .gmt, year: 2026, month: 12, day: 28
        ).date ?? .distantPast,
        prices: ClaudeModelPrices.prices
            .merging(OpenAIModelPrices.prices) { claude, _ in claude }
            .merging(GeminiModelPrices.prices) { listed, _ in listed })
}
