import SwiftUI

struct FilesPanelPositionButton: View {
    @AppStorage(FilesPanelPosition.userDefaultsKey) private var position = FilesPanelPosition.right

    var body: some View {
        FilesPanelHeaderIconButton(
            systemImage: position.other.systemImage,
            label: position == .right ? "Move the panel to the bottom" : "Move the panel to the right"
        ) {
            position = position.other
        }
        .accessibilityIdentifier("filesPanel.position")
        .onboardingTourStop(.filesPanelPosition)
    }
}
