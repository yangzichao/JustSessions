import SwiftUI

struct StatisticsBreakdownTable: View {
    let rows: StatisticsRows
    let measure: UsageMeasure

    private var largestValue: Double {
        max(rows.rows.first?.amounts.value(of: measure) ?? 0, rows.removedSessions?.value(of: measure) ?? 0)
    }

    var body: some View {
        VStack(spacing: 0) {
            StatisticsTableHeader()
            ThemeDivider()
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(rows.rows) { row in
                        StatisticsTableRow(row: row, share: share(of: row.amounts))
                    }
                    if let removedSessions = rows.removedSessions {
                        StatisticsTableRow(
                            title: Text("Sessions no longer listed (\(rows.removedSessionCount))"), amounts: removedSessions,
                            share: share(of: removedSessions))
                    }
                    if rows.hiddenRowCount > 0 {
                        Text("\(rows.hiddenRowCount) more with less usage")
                            .font(ThemeFont.detail)
                            .foregroundStyle(ThemePalette.secondaryText)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                    }
                }
            }
        }
        .background(ThemePalette.raisedSurface, in: RoundedRectangle(.card))
        .overlay(RoundedRectangle(.card).stroke(ThemePalette.hairline, lineWidth: 1))
        .accessibilityIdentifier("statistics.table")
    }

    private func share(of amounts: UsageAmounts) -> Double {
        largestValue > 0 ? amounts.value(of: measure) / largestValue : 0
    }
}
