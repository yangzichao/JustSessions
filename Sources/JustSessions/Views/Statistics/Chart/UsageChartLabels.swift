struct UsageChartLabels {
    private static let mostLabels = 7
    private static let shareKeptClearAtTheEnd = 0.05

    let labelledIntervals: [UsageDay]

    init(summary: UsageSummary) {
        let intervals = Array(
            sequence(first: summary.interval.start(of: summary.firstDay)) { summary.interval.next(after: $0) }
                .prefix { $0 <= summary.lastDay })
        let step = max(1, (intervals.count + Self.mostLabels - 1) / Self.mostLabels)
        labelledIntervals = stride(from: 0, to: intervals.count, by: step)
            .filter { (Double($0) + 0.5) / Double(intervals.count) <= 1 - Self.shareKeptClearAtTheEnd }
            .map { intervals[$0] }
    }
}
