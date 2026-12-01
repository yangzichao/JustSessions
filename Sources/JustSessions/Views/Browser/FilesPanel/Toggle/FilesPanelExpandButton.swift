import SwiftUI

struct FilesPanelExpandButton: View {
    @Binding var isExpanded: Bool

    private var label: LocalizedStringKey {
        isExpanded ? "Restore the panel" : "Expand the panel"
    }

    var body: some View {
        Button {
            isExpanded.toggle()
        } label: {
            Image(systemName: isExpanded ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                .frame(width: InterfaceScale.points(24), height: InterfaceScale.points(22))
                .contentShape(Rectangle())
        }
        .buttonStyle(ThemePlainButtonStyle())
        .windowMoveZoneExclusion()
        .foregroundStyle(ThemePalette.secondaryText)
        .help(label)
        .accessibilityLabel(label)
        .accessibilityIdentifier("filesPanel.expand")
    }
}
