import SwiftUI

struct FilesPanelToggleButton: View {
    static let width: CGFloat = 28

    @Binding var isFilesPanelShown: Bool

    private var actionName: LocalizedStringKey {
        isFilesPanelShown ? "Hide files" : "Show files"
    }

    var body: some View {
        Button {
            isFilesPanelShown.toggle()
        } label: {
            Image(systemName: "sidebar.right")
                .font(ThemeFont.glyph(.titleBar))
                .foregroundStyle(isFilesPanelShown ? AnyShapeStyle(ThemePalette.ink) : AnyShapeStyle(ThemePalette.secondaryText))
                .frame(width: Self.width, height: 22)
                .contentShape(Rectangle())
        }
        .buttonStyle(ThemePlainButtonStyle())
        .windowMoveZoneExclusion()
        .help(actionName)
        .accessibilityLabel(actionName)
        .accessibilityIdentifier("filesPanel.toggle")
    }
}
