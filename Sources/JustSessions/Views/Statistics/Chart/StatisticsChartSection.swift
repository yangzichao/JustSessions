import SwiftUI

struct StatisticsChartSection: View {
    let summary: UsageSummary
    @Binding var measure: UsageMeasure
    @Environment(\.locale) private var locale
    @State private var hoveredInterval: UsageDay?

    var body: some View {
        let columns = UsageChartColumns(summary: summary, measure: measure)

        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                shownSpan
                    .font(ThemeFont.detail)
                    .foregroundStyle(ThemePalette.secondaryText)
                    .lineLimit(1)
                Spacer(minLength: 0)
                ThemeSegmentedPicker(
                    "Measure", selection: $measure,
                    segments: UsageMeasure.allCases.map { ThemeSegment(value: $0, title: Text($0.title)) }
                )
                .fixedSize()
                .accessibilityIdentifier("statistics.measure")
            }
            StatisticsChartLegend(columns: columns, hoveredInterval: hoveredInterval, measure: measure)
            StatisticsChart(columns: columns, summary: summary, measure: measure, hoveredInterval: $hoveredInterval)
        }
    }

    private var shownSpan: Text {
        guard let hoveredInterval else { return Text("Whole period") }
        return Text(verbatim: summary.interval.title(startingOn: hoveredInterval, locale: locale))
    }
}
