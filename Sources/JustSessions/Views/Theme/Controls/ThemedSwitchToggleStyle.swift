import SwiftUI

/// A switch in the theme's colors, filled with the ink when on like `ThemedCheckboxToggleStyle`. The system switch
/// tints its track with the accent color, which ignores the chosen theme.
struct ThemedSwitchToggleStyle: ToggleStyle {
    var showsLabel = true

    func makeBody(configuration: Configuration) -> some View {
        Button {
            withAnimation(ThemeMotion.slide) { configuration.isOn.toggle() }
        } label: {
            HStack(spacing: 8) {
                if showsLabel {
                    configuration.label.foregroundStyle(ThemePalette.ink)
                }
                ThemedSwitchTrack(isOn: configuration.isOn)
            }
        }
        .buttonStyle(ThemePlainButtonStyle(showsHover: false))
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) { configuration.label }
                .toggleStyle(.switch)
        }
    }
}

private struct ThemedSwitchTrack: View {
    let isOn: Bool

    private var trackSize: CGSize { CGSize(width: InterfaceScale.points(30), height: InterfaceScale.points(18)) }
    private var knobInset: CGFloat { InterfaceScale.points(2) }
    private var knobDiameter: CGFloat { trackSize.height - 2 * knobInset }

    var body: some View {
        Capsule()
            .fill(isOn ? AnyShapeStyle(ThemePalette.ink) : AnyShapeStyle(ThemeColor(role: .line, opacity: 0.16)))
            .frame(width: trackSize.width, height: trackSize.height)
            .overlay(alignment: isOn ? .trailing : .leading) {
                Circle()
                    .fill(isOn ? AnyShapeStyle(ThemePalette.inkForeground) : AnyShapeStyle(Color.white))
                    .frame(width: knobDiameter, height: knobDiameter)
                    .themeShadow(.raisedSegment)
                    .padding(knobInset)
            }
    }
}
