import SwiftUI

struct ThemedSwitchToggleStyle: ToggleStyle {
    private static let trackSize = CGSize(width: 51, height: 31)
    private static let knobInset: CGFloat = 2

    func makeBody(configuration: Configuration) -> some View {
        Button {
            withAnimation(.snappy) { configuration.isOn.toggle() }
        } label: {
            HStack {
                configuration.label.foregroundStyle(ThemePalette.ink)
                Spacer(minLength: 8)
                track(isOn: configuration.isOn)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) { configuration.label }
        }
    }

    private func track(isOn: Bool) -> some View {
        let knobDiameter = Self.trackSize.height - 2 * Self.knobInset
        return Capsule()
            .fill(isOn ? AnyShapeStyle(ThemePalette.ink) : AnyShapeStyle(ThemeColor(role: .line, opacity: 0.16)))
            .frame(width: Self.trackSize.width, height: Self.trackSize.height)
            .overlay(alignment: isOn ? .trailing : .leading) {
                Circle()
                    .fill(isOn ? AnyShapeStyle(ThemePalette.inkForeground) : AnyShapeStyle(Color.white))
                    .frame(width: knobDiameter, height: knobDiameter)
                    .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
                    .padding(Self.knobInset)
            }
    }
}
