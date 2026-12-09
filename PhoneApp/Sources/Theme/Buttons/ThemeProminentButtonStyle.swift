import SwiftUI

struct ThemeProminentButtonStyle: ButtonStyle {
    @Environment(\.controlSize) private var controlSize

    func makeBody(configuration: Configuration) -> some View {
        let metrics = ThemeButtonMetrics(controlSize: controlSize)
        configuration.label
            .font(metrics.font.weight(.semibold))
            .foregroundStyle(ThemePalette.inkForeground)
            .padding(.horizontal, metrics.horizontalPadding)
            .frame(minHeight: metrics.minimumHeight)
            .background(metrics.shape.fill(ThemePalette.ink))
            .contentShape(metrics.shape)
            .modifier(ThemeButtonPressFeedback(isPressed: configuration.isPressed))
    }
}
