import SwiftUI

struct FilesPanelFileList: View {
    let store: ConversationStore
    let browser: ProjectFileBrowser
    let shownFile: ProjectFileReference?
    let scrollPlaces: FilesPanelScrollPlaces
    @Binding var searchText: String
    let onOpenFile: (ProjectFileReference) -> Void
    let onKeepFileOpen: (ProjectFileReference) -> Void

    var body: some View {
        VStack(spacing: 0) {
            if let project = browser.project, !browser.isHostDisconnected {
                FilesPanelSearchField(
                    text: $searchText, projectName: store.projectDisplayName(forProjectPath: project.key),
                    sshDestination: project.host.sshDestination)
            }
            ProjectFileTreeView(
                store: store, browser: browser, shownFile: shownFile, searchText: searchText, scrollPlaces: scrollPlaces,
                onShowFile: onOpenFile, onKeepFileOpen: onKeepFileOpen)
        }
    }
}
