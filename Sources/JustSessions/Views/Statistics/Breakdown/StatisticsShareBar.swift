import SwiftUI

struct StatisticsShareBar: View {
    private static let thickness: CGFloat = 4

    let share: Double
    var fill: AnyShapeStyle = AnyShapeStyle(ThemePalette.secondaryText)

    var body: some View {
        Capsule()
            .fill(ThemePalette.trackFill)
            .overlay(alignment: .leading) {
                Capsule()
                    .fill(fill)
                    .frame(width: StatisticsTableColumns.share * min(max(share, 0), 1))
            }
            .frame(width: StatisticsTableColumns.share, height: Self.thickness)
            .accessibilityHidden(true)
    }
}
