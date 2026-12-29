import SwiftUI

struct StatisticsShareBar: View {
    private static let thickness: CGFloat = 4

    let share: Double

    var body: some View {
        Capsule()
            .fill(ThemePalette.trackFill)
            .overlay(alignment: .leading) {
                Capsule()
                    .fill(ThemePalette.secondaryText)
                    .frame(width: StatisticsTableColumns.share * share)
            }
            .frame(width: StatisticsTableColumns.share, height: Self.thickness)
            .accessibilityHidden(true)
    }
}
