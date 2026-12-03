import SwiftUI

struct SSHProjectRereading: ViewModifier {
    let store: ConversationStore
    let panel: ProjectFilesPanelModel

    func body(content: Content) -> some View {
        content
            .background(WindowComingForwardReader { panel.rereadSSHProject(after: .windowCameForward) })
            .onChange(of: store.latestProjectCLIStops) { _, stops in
                guard let projectKey = panel.browser.project?.key, stops?.projectKeys.contains(projectKey) == true else { return }
                panel.rereadSSHProject(after: .cliStopped)
            }
    }
}
