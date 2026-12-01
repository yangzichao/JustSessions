import SwiftUI

struct FilesPanelFileList: View {
    let store: ConversationStore
    let browser: ProjectFileBrowser
    let shownFile: ProjectFileReference?
    @Binding var searchText: String
    let onOpenFile: (ProjectFileReference) -> Void
    let onKeepFileOpen: (ProjectFileReference) -> Void

    var body: some View {
        VStack(spacing: 0) {
            if browser.project != nil, !browser.isHostDisconnected {
                FilesPanelSearchField(text: $searchText)
            }
            ProjectFileTreeView(
                store: store, browser: browser, shownFile: shownFile, searchText: searchText, onShowFile: onOpenFile,
                onKeepFileOpen: onKeepFileOpen)
        }
    }
}
