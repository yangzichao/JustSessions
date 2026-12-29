struct UsageAmounts: Equatable, Sendable {
    var responseCount: Int64 = 0
    var tokens = TokenCounts()
    var costInUSD: Double = 0
    /// Tokens of models without a known price, which the cost leaves out.
    var unpricedTokenCount: Int64 = 0
    var codexCredits: Double = 0
    var kiroCredits: Double = 0

    static func += (amounts: inout UsageAmounts, added: UsageAmounts) {
        amounts.responseCount += added.responseCount
        amounts.tokens += added.tokens
        amounts.costInUSD += added.costInUSD
        amounts.unpricedTokenCount += added.unpricedTokenCount
        amounts.codexCredits += added.codexCredits
        amounts.kiroCredits += added.kiroCredits
    }

    func value(of measure: UsageMeasure) -> Double {
        switch measure {
        case .cost: costInUSD
        case .tokens: Double(tokens.total)
        }
    }
}
