import SwiftUI

struct StatisticsEmptyMessage: View {
    private static let height: CGFloat = 240

    let isCounting: Bool
    let failure: String?

    var body: some View {
        Group {
            if failure != nil {
                Text("Usage couldn't be counted.")
            } else if isCounting {
                Text("Counting your sessions…")
            } else {
                Text("No usage in this period")
            }
        }
        .font(ThemeFont.callout)
        .foregroundStyle(ThemePalette.secondaryText)
        .frame(maxWidth: .infinity, minHeight: InterfaceScale.points(Self.height))
    }
}
