struct UsageSummary: Equatable, Sendable {
    struct Bar: Equatable, Sendable, Identifiable {
        let intervalStart: UsageDay
        let provider: ConversationProvider
        let amounts: UsageAmounts

        var id: String { "\(intervalStart.number) \(provider.rawValue)" }
    }

    var total = UsageAmounts()
    var sessionCount = 0
    var firstDay: UsageDay
    var lastDay: UsageDay
    var interval = UsageChartInterval.day
    var bars: [Bar] = []
    var rows: [UsageBreakdown: [UsageBreakdownRow]] = [:]
    var unpricedModels: [String] = []
}
