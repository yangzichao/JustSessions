import SwiftUI

struct FilesPanelPositionButton: View {
    @AppStorage(FilesPanelPosition.userDefaultsKey) private var position = FilesPanelPosition.right

    private var label: LocalizedStringKey {
        position == .right ? "Move the panel to the bottom" : "Move the panel to the right"
    }

    var body: some View {
        Button {
            position = position.other
        } label: {
            Image(systemName: position.other.systemImage)
                .frame(width: InterfaceScale.points(24), height: InterfaceScale.points(22))
                .contentShape(Rectangle())
        }
        .buttonStyle(ThemePlainButtonStyle())
        .foregroundStyle(ThemePalette.secondaryText)
        .helpTag(label)
        .accessibilityLabel(label)
        .accessibilityIdentifier("filesPanel.position")
        .onboardingTourStop(.filesPanelPosition)
    }
}
