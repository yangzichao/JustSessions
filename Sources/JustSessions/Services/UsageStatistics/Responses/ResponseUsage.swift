/// One model response. Its key is the same wherever the response is written: Claude Code writes a response once for each
/// of its content blocks, and a fork's file repeats its parent's responses.
struct ResponseUsage: Equatable, Sendable {
    let key: Int64
    var respondedAt: Int64
    var modelID: String
    var conditions: UsagePricingConditions
    var tokens = TokenCounts()
    var webSearchCount: Int64 = 0
    var recordedCostInUSD: Double = 0
    var credits: Double = 0

    var isEmpty: Bool { tokens.total == 0 && webSearchCount == 0 && recordedCostInUSD == 0 && credits == 0 }

    /// A response written while it streams counts less than the finished one, and a copy may carry the time it was made.
    func merged(with other: ResponseUsage) -> ResponseUsage {
        var merged = other.isMoreComplete(than: self) ? other : self
        merged.respondedAt = min(respondedAt, other.respondedAt)
        return merged
    }

    private func isMoreComplete(than other: ResponseUsage) -> Bool {
        (tokens.total, credits, recordedCostInUSD) > (other.tokens.total, other.credits, other.recordedCostInUSD)
    }
}
