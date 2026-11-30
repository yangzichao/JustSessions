import SwiftUI

@MainActor
enum SettingsSliderMetrics {
    static var sliderWidth: CGFloat { InterfaceScale.points(180) }
    static var valueWidth: CGFloat { InterfaceScale.points(42) }
}

struct SettingsSliderControl<Value: BinaryFloatingPoint, ValueLabel: View>: View where Value.Stride: BinaryFloatingPoint {
    @Binding var value: Value
    let range: ClosedRange<Value>
    let step: Value.Stride
    let accessibilityLabel: LocalizedStringKey
    @ViewBuilder let valueLabel: () -> ValueLabel

    var body: some View {
        HStack(spacing: 10) {
            Slider(value: $value, in: range, step: step)
                .accessibilityLabel(accessibilityLabel)
                .frame(width: SettingsSliderMetrics.sliderWidth)
            valueLabel()
                .font(ThemeFont.body)
                .foregroundStyle(ThemePalette.secondaryText)
                .monospacedDigit()
                .frame(width: SettingsSliderMetrics.valueWidth, alignment: .trailing)
        }
    }
}
