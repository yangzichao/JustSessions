import SwiftUI

struct StatisticsPeriodPicker: View {
    @Binding var period: UsagePeriod

    var body: some View {
        ThemeSegmentedPicker(
            "Period", selection: $period,
            segments: UsagePeriod.allCases.map { ThemeSegment(value: $0, title: Text($0.title)) }
        )
        .accessibilityIdentifier("statistics.period")
    }
}

extension UsagePeriod {
    fileprivate var title: LocalizedStringKey {
        switch self {
        case .today: "Today"
        case .last7Days: "7 days"
        case .last30Days: "30 days"
        case .last90Days: "90 days"
        case .allTime: "All time"
        }
    }
}
