import SwiftUI

struct FilesPanelToggleButton: View {
    static let width: CGFloat = 28
    static let trailingInset: CGFloat = 8

    @Binding var isFilesPanelShown: Bool
    @AppStorage(FilesPanelPosition.userDefaultsKey) private var position = FilesPanelPosition.right

    private var actionName: LocalizedStringKey {
        isFilesPanelShown ? "Hide files" : "Show files"
    }

    private var helpText: LocalizedStringKey {
        isFilesPanelShown ? "Hide files (⌥⌘B)" : "Show files (⌥⌘B)"
    }

    var body: some View {
        Button {
            isFilesPanelShown.toggle()
        } label: {
            Image(systemName: position.systemImage)
                .font(ThemeFont.glyph(.titleBar))
                .foregroundStyle(isFilesPanelShown ? AnyShapeStyle(ThemePalette.ink) : AnyShapeStyle(ThemePalette.secondaryText))
                .frame(width: Self.width, height: 22)
                .contentShape(Rectangle())
        }
        .buttonStyle(ThemePlainButtonStyle())
        .windowMoveZoneExclusion()
        .helpTag(helpText)
        .accessibilityLabel(actionName)
        .accessibilityIdentifier("filesPanel.toggle")
    }
}
