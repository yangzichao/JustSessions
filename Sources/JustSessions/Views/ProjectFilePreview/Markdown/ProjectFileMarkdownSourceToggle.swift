import SwiftUI

struct ProjectFileMarkdownSourceToggle: View {
    @Binding var showsSource: Bool

    var body: some View {
        FilesPanelHeaderIconButton(
            systemImage: "chevron.left.forwardslash.chevron.right",
            label: showsSource ? "Show rendered Markdown" : "Show Markdown source",
            isOn: showsSource
        ) {
            showsSource.toggle()
        }
        .accessibilityIdentifier("filePreview.markdownSourceToggle")
    }
}
