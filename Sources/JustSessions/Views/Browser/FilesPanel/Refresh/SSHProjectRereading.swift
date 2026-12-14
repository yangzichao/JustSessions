import SwiftUI

struct SSHProjectRereading: ViewModifier {
    let store: ConversationStore
    let panels: ProjectFilesPanels

    func body(content: Content) -> some View {
        content
            .background(WindowComingForwardReader { panels.shown.rereadSSHProject(after: .windowCameForward) })
            .onChange(of: store.latestProjectCLIStops) { _, stops in
                guard let projectKey = panels.shown.project?.key, stops?.projectKeys.contains(projectKey) == true else { return }
                panels.shown.rereadSSHProject(after: .cliStopped)
            }
    }
}
