import SwiftUI

struct FilesPanelHeaderFileMenu: View {
    let file: ProjectFileReference
    let onError: @MainActor (String) -> Void

    var body: some View {
        Menu {
            ProjectFileMenuItems(item: file, isFolder: false, onError: onError)
        } label: {
            FilesPanelHeaderIcon(systemImage: "ellipsis")
        }
        .menuStyle(.button)
        .menuIndicator(.hidden)
        .buttonStyle(ThemePlainButtonStyle())
        .fixedSize()
        .helpTag("More actions")
        .accessibilityLabel("More actions")
    }
}
