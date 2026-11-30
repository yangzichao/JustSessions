import SwiftUI

struct ProjectFilesFollowing: ViewModifier {
    let store: ConversationStore
    let panel: ProjectFilesPanelModel
    let isPanelShown: Bool
    let previewedConversation: Conversation?

    @SceneStorage("filesPanelProjectKey") private var savedProjectKey = ""

    func body(content: Content) -> some View {
        content
            .onAppear(perform: showInitialProject)
            .onChange(of: isPanelShown, initial: true) { _, isShown in
                panel.browser.setShown(isShown)
            }
            .onChange(of: store.selectedTerminal?.projectDirectoryKey) { _, projectKey in
                if let projectKey { follow(projectKey) }
            }
            .onChange(of: previewedConversation?.projectDirectoryKey) { _, projectKey in
                if let projectKey, store.selectedTerminalID == nil { follow(projectKey) }
            }
            .onChange(of: panel.browser.project?.key) { _, projectKey in
                if let projectKey { savedProjectKey = projectKey }
            }
            .onChange(of: panel.browser.project.map { store.isDisconnected($0.host) } ?? false) { _, isDisconnected in
                panel.browser.setHostDisconnected(isDisconnected)
            }
    }

    private func showInitialProject() {
        guard panel.browser.project == nil else { return }
        let currentProjectKey = store.selectedTerminal?.projectDirectoryKey ?? previewedConversation?.projectDirectoryKey
        if let projectKey = currentProjectKey ?? (savedProjectKey.isEmpty ? nil : savedProjectKey) {
            follow(projectKey)
        }
    }

    private func follow(_ projectKey: String) {
        let location = ProjectLocation(key: projectKey)
        panel.follow(location, hostIsDisconnected: store.isDisconnected(location.host))
    }
}
