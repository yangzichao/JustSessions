import SwiftUI

struct StatisticsBreakdownSection: View {
    let summary: UsageSummary
    let store: ConversationStore
    let measure: UsageMeasure
    @Binding var breakdown: UsageBreakdown

    private var offeredBreakdowns: [UsageBreakdown] {
        UsageBreakdown.allCases.filter { $0 != .host || (summary.rows[.host]?.count ?? 0) > 1 }
    }

    var body: some View {
        let shownBreakdown = offeredBreakdowns.contains(breakdown) ? breakdown : .provider

        VStack(alignment: .leading, spacing: 8) {
            ThemeSegmentedPicker(
                "Break down by", selection: Binding(get: { shownBreakdown }, set: { breakdown = $0 }),
                segments: offeredBreakdowns.map { ThemeSegment(value: $0, title: Text($0.title)) }
            )
            .fixedSize()
            .accessibilityIdentifier("statistics.breakdown")
            StatisticsBreakdownTable(rows: StatisticsRows(of: shownBreakdown, in: summary, store: store), measure: measure)
        }
    }
}

extension UsageBreakdown {
    fileprivate var title: LocalizedStringKey {
        switch self {
        case .provider: "CLIs"
        case .model: "Models"
        case .project: "Projects"
        case .session: "Sessions"
        case .host: "Hosts"
        }
    }
}
