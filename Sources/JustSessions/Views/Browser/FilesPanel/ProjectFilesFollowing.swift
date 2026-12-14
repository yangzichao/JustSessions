import SwiftUI

struct ProjectFilesFollowing: ViewModifier {
    private struct Followed: Equatable {
        let owner: ProjectFilesPanelOwner
        let project: ProjectLocation
    }

    let store: ConversationStore
    let panels: ProjectFilesPanels
    let isPanelShown: Bool
    let previewedConversation: Conversation?

    @SceneStorage("filesPanelProjectKey") private var savedProjectKey = ""

    func body(content: Content) -> some View {
        content
            .onAppear(perform: showInitialProject)
            .onChange(of: isPanelShown, initial: true) { _, isShown in
                panels.setShown(isShown)
            }
            .onChange(of: followed) { _, followed in
                if let followed { follow(followed) }
            }
            .onChange(of: Set(store.terminalSessions.map(\.filesPanelID))) { _, openTabPanelIDs in
                panels.closePanels(ofTabsOtherThan: openTabPanelIDs)
            }
            .onChange(of: panels.shown.project?.key) { _, projectKey in
                if let projectKey { savedProjectKey = projectKey }
            }
            .onChange(of: panels.shown.project.map { store.isDisconnected($0.host) } ?? false) { _, isDisconnected in
                panels.shown.setHostDisconnected(isDisconnected)
            }
    }

    private var followed: Followed? {
        if let tab = store.selectedTerminal {
            return Followed(owner: .tab(tab.filesPanelID), project: ProjectLocation(key: tab.projectDirectoryKey))
        }
        guard store.selectedTerminalID == nil, let previewedConversation else { return nil }
        return followingPreview(ofProject: previewedConversation.projectDirectoryKey)
    }

    private func showInitialProject() {
        guard panels.shown.project == nil else { return }
        if let followed {
            follow(followed)
        } else if !savedProjectKey.isEmpty {
            follow(followingPreview(ofProject: savedProjectKey))
        }
    }

    private func followingPreview(ofProject projectKey: String) -> Followed {
        let project = ProjectLocation(key: projectKey)
        return Followed(owner: .previewedSession(project: project), project: project)
    }

    private func follow(_ followed: Followed) {
        panels.follow(followed.project, for: followed.owner, hostIsDisconnected: store.isDisconnected(followed.project.host))
    }
}
