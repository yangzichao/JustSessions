import SwiftUI

struct SidebarProjectFilesPanel {
    let store: ConversationStore
    let browser: ProjectFileBrowser
    let shownFile: ProjectFileReference?
    let onChooseProject: (ProjectLocation) -> Void
    let onShowFile: (ProjectFileReference) -> Void

    @MainActor
    func view(searchText: String) -> SidebarProjectFilesView {
        SidebarProjectFilesView(
            store: store, browser: browser, shownFile: shownFile, searchText: searchText, onChooseProject: onChooseProject,
            onShowFile: onShowFile)
    }
}
