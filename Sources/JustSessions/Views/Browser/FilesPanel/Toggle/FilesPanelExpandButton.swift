import SwiftUI

struct FilesPanelExpandButton: View {
    @Binding var isExpanded: Bool

    var body: some View {
        FilesPanelHeaderIconButton(
            systemImage: isExpanded ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right",
            label: isExpanded ? "Restore the panel" : "Expand the panel"
        ) {
            isExpanded.toggle()
        }
        .accessibilityIdentifier("filesPanel.expand")
    }
}
