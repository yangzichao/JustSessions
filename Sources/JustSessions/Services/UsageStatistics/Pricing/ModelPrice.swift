/// US dollars for a million tokens.
struct ModelPrice: Equatable, Sendable {
    struct LongContext: Equatable, Sendable {
        let startsAbove: UsagePricingConditions.PromptSize
        let promptMultiplier: Double
        let outputMultiplier: Double
    }

    let uncachedInput: Double
    let cacheRead: Double
    let cacheWrite: Double
    let longLivedCacheWrite: Double
    let output: Double
    var longContext: LongContext?
    var fastMultiplier: Double = 1
    var ultrafastMultiplier: Double = 1
    var usOnlyMultiplier: Double = 1
    var webSearch: Double = 0

    func cost(of tokens: TokenCounts, webSearchCount: Int64, under conditions: UsagePricingConditions) -> Double {
        let promptCost =
            Double(tokens.uncachedInput) * uncachedInput + Double(tokens.cacheRead) * cacheRead
            + Double(tokens.cacheWrite) * cacheWrite + Double(tokens.longLivedCacheWrite) * longLivedCacheWrite
        let outputCost = Double(tokens.output) * output
        let isLong = longContext.map { conditions.promptSize > $0.startsAbove } ?? false
        let tokenCost =
            promptCost * (isLong ? longContext?.promptMultiplier ?? 1 : 1) + outputCost * (isLong ? longContext?.outputMultiplier ?? 1 : 1)
        return tokenCost / 1_000_000 * speedMultiplier(conditions.speed) * (conditions.runsOnlyInTheUS ? usOnlyMultiplier : 1)
            + Double(webSearchCount) * webSearch
    }

    func speedMultiplier(_ speed: UsagePricingConditions.Speed) -> Double {
        switch speed {
        case .standard: 1
        case .fast: fastMultiplier
        case .ultrafast: ultrafastMultiplier
        }
    }
}
