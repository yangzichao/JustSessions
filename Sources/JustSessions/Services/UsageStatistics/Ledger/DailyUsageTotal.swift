struct DailyUsageTotal: Sendable {
    let day: UsageDay
    let session: Int64
    let modelID: String
    let conditions: UsagePricingConditions
    var sums: UsageSums
}

struct UsageSums: Equatable, Sendable {
    var responseCount: Int64 = 0
    var tokens = TokenCounts()
    var webSearchCount: Int64 = 0
    var recordedCostInUSD: Double = 0
    var credits: Double = 0

    mutating func add(_ response: ResponseUsage) {
        responseCount += 1
        tokens += response.tokens
        webSearchCount += response.webSearchCount
        recordedCostInUSD += response.recordedCostInUSD
        credits += response.credits
    }

    mutating func remove(_ response: ResponseUsage) {
        responseCount -= 1
        tokens -= response.tokens
        webSearchCount -= response.webSearchCount
        recordedCostInUSD -= response.recordedCostInUSD
        credits -= response.credits
    }
}
