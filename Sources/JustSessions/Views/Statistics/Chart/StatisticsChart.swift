import Charts
import SwiftUI

struct StatisticsChart: View {
    private static let height: CGFloat = 140
    private static let widestBar: CGFloat = 24
    private static let barShareOfInterval: CGFloat = 0.7
    private static let gapBetweenSegments: CGFloat = 1

    let columns: UsageChartColumns
    let summary: UsageSummary
    let measure: UsageMeasure
    @Binding var hoveredInterval: UsageDay?
    @Environment(\.locale) private var locale
    @State private var plotWidth: CGFloat = 0

    var body: some View {
        let format = UsageFormat(locale: locale)
        let gap = columns.highestTotal * Self.gapBetweenSegments / InterfaceScale.points(Self.height)

        Chart(columns.segments) { segment in
            BarMark(
                x: .value("Date", middle(of: segment.intervalStart)),
                yStart: .value(measure.title, segment.start),
                yEnd: .value(measure.title, segment.isTop ? segment.end : max(segment.start, segment.end - gap)),
                width: .fixed(barWidth)
            )
            .foregroundStyle(segment.provider.tintColor)
            .opacity(hoveredInterval == nil || hoveredInterval == segment.intervalStart ? 1 : 0.4)
            .accessibilityLabel(Text(verbatim: summary.interval.title(startingOn: segment.intervalStart, locale: locale)))
            .accessibilityValue(
                Text(verbatim: "\(segment.provider.rawValue), \(format.value(segment.value, of: measure))"))
        }
        .chartXScale(domain: intervalStart(of: summary.firstDay)...end(of: summary.interval.start(of: summary.lastDay)))
        .chartXAxis {
            AxisMarks(values: UsageChartLabels(summary: summary).labelledIntervals.map(middle(of:))) { mark in
                AxisValueLabel(anchor: .top) {
                    if let date = mark.as(Date.self) {
                        Text(verbatim: startOfInterval(containing: date).midnightInGMT.formatted(dateStyle))
                            .font(ThemeFont.caption)
                            .foregroundStyle(ThemePalette.secondaryText)
                            .fixedSize()
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { mark in
                AxisGridLine().foregroundStyle(ThemePalette.hairline)
                AxisValueLabel {
                    if let value = mark.as(Double.self) {
                        Text(verbatim: axisLabel(value, format))
                            .font(ThemeFont.caption)
                            .foregroundStyle(ThemePalette.secondaryText)
                            .monospacedDigit()
                    }
                }
            }
        }
        .chartOverlay { proxy in
            GeometryReader { geometry in
                let plotFrame = proxy.plotFrame.map { geometry[$0] } ?? .zero
                Color.clear
                    .contentShape(Rectangle())
                    .onContinuousHover { phase in
                        switch phase {
                        case .active(let point): hoveredInterval = interval(at: point.x - plotFrame.minX, in: proxy)
                        case .ended: hoveredInterval = nil
                        }
                    }
                    .onChange(of: plotFrame.width, initial: true) { plotWidth = plotFrame.width }
            }
        }
        .environment(\.calendar, .gmt)
        .environment(\.timeZone, .gmt)
        .frame(height: InterfaceScale.points(Self.height))
        .accessibilityIdentifier("statistics.chart")
    }

    private var dateStyle: Date.FormatStyle {
        let style = Date.FormatStyle(locale: locale, calendar: .gmt, timeZone: .gmt)
        return summary.interval == .month ? style.year(.twoDigits).month(.abbreviated) : style.month(.abbreviated).day()
    }

    private var barWidth: CGFloat {
        let days = CGFloat(summary.lastDay.number - summary.firstDay.number + 1)
        let daysInInterval: CGFloat =
            switch summary.interval {
            case .day: 1
            case .week: 7
            case .month: 30
            }
        return min(Self.widestBar, max(1, plotWidth * daysInInterval / max(days, daysInInterval) * Self.barShareOfInterval))
    }

    private func startOfInterval(containing date: Date) -> UsageDay {
        summary.interval.start(of: UsageDay(containing: date, in: .gmt))
    }

    private func intervalStart(of day: UsageDay) -> Date {
        summary.interval.start(of: day).midnightInGMT
    }

    private func end(of intervalStart: UsageDay) -> Date {
        summary.interval.next(after: intervalStart).midnightInGMT
    }

    private func middle(of intervalStart: UsageDay) -> Date {
        let start = intervalStart.midnightInGMT
        return start.addingTimeInterval(end(of: intervalStart).timeIntervalSince(start) / 2)
    }

    private func axisLabel(_ value: Double, _ format: UsageFormat) -> String {
        switch measure {
        case .cost: format.axisCost(value, largest: columns.highestTotal)
        case .tokens: format.tokens(Int64(value))
        }
    }

    private func interval(at x: CGFloat, in proxy: ChartProxy) -> UsageDay? {
        guard x >= 0, x <= plotWidth, let date = proxy.value(atX: x, as: Date.self) else { return nil }
        let start = startOfInterval(containing: date)
        return start <= summary.lastDay ? start : nil
    }
}
