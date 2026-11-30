import SwiftUI

struct SettingsCard<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ThemePalette.raisedSurface, in: RoundedRectangle(.panel))
        .clipShape(RoundedRectangle(.panel))
        .overlay(RoundedRectangle(.panel).strokeBorder(ThemePalette.hairline))
    }
}

struct SettingsRowDivider: View {
    var body: some View {
        ThemeDivider().padding(.horizontal, SettingsRowMetrics.horizontalPadding)
    }
}
