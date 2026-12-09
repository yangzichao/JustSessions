import SwiftUI

struct QuietBorderedButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.controlSize) private var controlSize

    func makeBody(configuration: Configuration) -> some View {
        let metrics = ThemeButtonMetrics(controlSize: controlSize)
        configuration.label
            .font(metrics.font.weight(.medium))
            .foregroundStyle(configuration.role == .destructive ? ThemePalette.errorText : ThemePalette.ink)
            .padding(.horizontal, metrics.horizontalPadding)
            .frame(minHeight: metrics.minimumHeight)
            .background(metrics.shape.fill(ThemePalette.raisedSurface))
            .overlay(metrics.shape.strokeBorder(ThemePalette.hairline))
            .contentShape(metrics.shape)
            .overlay {
                if isEnabled && configuration.isPressed {
                    metrics.shape.fill(ThemePalette.pressedFill).allowsHitTesting(false)
                }
            }
            .modifier(ThemeButtonPressFeedback(isPressed: configuration.isPressed))
    }
}
