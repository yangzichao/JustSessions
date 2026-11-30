import SwiftUI

enum SettingsLinkRowDestination {
    case website(URL)
    case page(action: () -> Void)

    var trailingSymbolName: String {
        switch self {
        case .website: "arrow.up.right"
        case .page: "chevron.right"
        }
    }
}

struct SettingsLinkRow: View {
    let title: LocalizedStringKey
    let destination: SettingsLinkRowDestination

    var body: some View {
        switch destination {
        case .website(let url):
            Link(destination: url) { rowContent }
                .buttonStyle(SettingsLinkRowButtonStyle())
        case .page(let action):
            Button(action: action) { rowContent }
                .buttonStyle(SettingsLinkRowButtonStyle())
        }
    }

    private var rowContent: some View {
        SettingsRow {
            SettingsRowLabel(title: Text(title))
        } control: {
            Image(systemName: destination.trailingSymbolName)
                .font(ThemeFont.callout.weight(.semibold))
                .foregroundStyle(ThemePalette.tertiaryText)
        }
        .contentShape(Rectangle())
    }
}

private struct SettingsLinkRowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        SettingsLinkRowSurface(label: configuration.label, isPressed: configuration.isPressed)
    }
}

private struct SettingsLinkRowSurface<Label: View>: View {
    let label: Label
    let isPressed: Bool
    @State private var isHovered = false

    var body: some View {
        label
            .background(isHovered ? AnyShapeStyle(ThemePalette.hoverFill) : AnyShapeStyle(Color.clear))
            .onHover { isHovered = $0 }
            .modifier(ThemeButtonPressFeedback(isPressed: isPressed))
    }
}
