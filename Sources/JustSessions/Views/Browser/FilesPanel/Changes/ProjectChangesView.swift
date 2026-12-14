import SwiftUI

struct ProjectChangesView: View {
    let store: ConversationStore
    let changesModel: ProjectChangesModel
    let scrollPlaces: FilesPanelScrollPlaces

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityIdentifier("filesPanel.changes")
    }

    @ViewBuilder
    private var content: some View {
        if let project = changesModel.project {
            if let destination = project.host.sshDestination, changesModel.isHostDisconnected {
                FilesPanelNoteWithAction(
                    systemImage: "network.slash", text: Text("\(destination) is disconnected. Connect to see its changes."),
                    actionTitle: "Connect"
                ) {
                    store.connectHost(destination)
                }
            } else if let changes = changesModel.changes {
                FilesPanelSplit(showsSecond: changesModel.selectedChange != nil) {
                    ProjectChangesList(
                        changes: changes, host: project.host, selectedChangePath: changesModel.selectedChange?.path,
                        scrollPlaces: scrollPlaces, onSelect: changesModel.select, onError: store.showError)
                } second: {
                    ProjectFileDiffPane(store: store, changesModel: changesModel, scrollPlaces: scrollPlaces)
                }
            } else if let failure = changesModel.failure {
                FilesPanelNoteWithAction(
                    systemImage: failure == .notRepository ? "arrow.triangle.branch" : "exclamationmark.triangle",
                    text: Text(verbatim: failure.localizedDescription), actionTitle: "Try again", action: changesModel.refresh)
            } else {
                ProgressView().controlSize(.small).frame(maxHeight: .infinity)
            }
        } else {
            FilesPanelNote(systemImage: "arrow.triangle.branch", Text("Select a tab or a session to see its project's changes."))
        }
    }
}
