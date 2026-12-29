struct UsageChartColumns {
    struct Segment: Identifiable {
        let intervalStart: UsageDay
        let provider: ConversationProvider
        let start: Double
        let end: Double
        let isTop: Bool

        var id: String { "\(intervalStart.number) \(provider.rawValue)" }
        var value: Double { end - start }
    }

    let segments: [Segment]
    let providers: [ConversationProvider]
    let highestTotal: Double
    private let totals: [ConversationProvider: Double]

    init(summary: UsageSummary, measure: UsageMeasure) {
        var segments: [Segment] = []
        var totals: [ConversationProvider: Double] = [:]
        var highestTotal: Double = 0
        for bars in Dictionary(grouping: summary.bars, by: \.intervalStart).values {
            let ordered =
                bars.sorted { $0.provider.chartPosition < $1.provider.chartPosition }
                .map { ($0, $0.amounts.value(of: measure)) }.filter { $0.1 > 0 }
            var height: Double = 0
            for (position, (bar, value)) in ordered.enumerated() {
                segments.append(
                    Segment(
                        intervalStart: bar.intervalStart, provider: bar.provider, start: height, end: height + value,
                        isTop: position == ordered.count - 1))
                height += value
                totals[bar.provider, default: 0] += value
            }
            highestTotal = max(highestTotal, height)
        }
        self.segments = segments.sorted { ($0.intervalStart, $0.start) < ($1.intervalStart, $1.start) }
        self.highestTotal = highestTotal
        self.totals = totals
        providers = totals.keys.sorted { $0.chartPosition < $1.chartPosition }
    }

    func value(of provider: ConversationProvider, in interval: UsageDay?) -> Double {
        guard let interval else { return totals[provider] ?? 0 }
        return segments.first { $0.intervalStart == interval && $0.provider == provider }?.value ?? 0
    }
}
