import SwiftUI

struct ProjectFilesFollowing: ViewModifier {
    let store: ConversationStore
    let browser: ProjectFileBrowser
    let preview: ProjectFilePreviewModel
    let sessionSelection: SessionMultiSelection
    let previewedConversation: Conversation?

    @SceneStorage("sidebarFilesProjectKey") private var savedProjectKey = ""

    func body(content: Content) -> some View {
        content
            .onAppear(perform: showInitialProject)
            .onChange(of: store.selectedTerminal?.projectDirectoryKey) { _, projectKey in
                if let projectKey { show(projectKey) }
            }
            .onChange(of: previewedConversation?.projectDirectoryKey) { _, projectKey in
                if let projectKey { show(projectKey) }
            }
            .onChange(of: browser.project?.key) { _, projectKey in
                if let projectKey { savedProjectKey = projectKey }
            }
            .onChange(of: sessionSelection.selectedConversationIDs.isEmpty) { _, isEmpty in
                if !isEmpty { preview.clear() }
            }
            .onChange(of: browser.project.map { store.isDisconnected($0.host) } ?? false) { _, isDisconnected in
                browser.setHostDisconnected(isDisconnected)
            }
    }

    private func showInitialProject() {
        guard browser.project == nil else { return }
        let projectKey =
            savedProjectKey.isEmpty
            ? store.selectedTerminal?.projectDirectoryKey ?? previewedConversation?.projectDirectoryKey : savedProjectKey
        if let projectKey { show(projectKey) }
    }

    private func show(_ projectKey: String) {
        let location = ProjectLocation(key: projectKey)
        browser.show(location, hostIsDisconnected: store.isDisconnected(location.host))
    }
}
