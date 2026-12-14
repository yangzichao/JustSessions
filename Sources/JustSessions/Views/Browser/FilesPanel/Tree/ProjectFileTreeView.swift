import SwiftUI

struct ProjectFileTreeView: View {
    let store: ConversationStore
    let browser: ProjectFileBrowser
    let shownFile: ProjectFileReference?
    let searchText: String
    let scrollPlaces: FilesPanelScrollPlaces
    let onShowFile: (ProjectFileReference) -> Void
    let onKeepFileOpen: (ProjectFileReference) -> Void

    var searcher = ProjectFileNameSearcher()

    private var isSearching: Bool {
        !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityIdentifier("filesPanel.tree")
    }

    @ViewBuilder
    private var content: some View {
        if let project = browser.project {
            if let destination = project.host.sshDestination, browser.isHostDisconnected {
                disconnectedNote(destination)
            } else if isSearching {
                ProjectFileSearchResults(
                    project: project, query: searchText, shownFile: shownFile, searcher: searcher, onShowFile: onShowFile,
                    onKeepFileOpen: onKeepFileOpen, onError: store.showError)
            } else {
                tree(of: project)
            }
        } else {
            FilesPanelNote(systemImage: "folder", Text("Select a tab or a session to see its project's files."))
        }
    }

    @ViewBuilder
    private func tree(of project: ProjectLocation) -> some View {
        if let failure = browser.rootFailure, browser.tree?.hasListedRoot != true {
            FilesPanelNoteWithAction(
                systemImage: "exclamationmark.triangle", text: Text(verbatim: failure), actionTitle: "Try again",
                action: browser.refresh)
        } else if browser.isLoadingRoot || browser.tree?.hasListedRoot != true {
            ProgressView().controlSize(.small).frame(maxHeight: .infinity)
        } else if browser.tree?.isRootEmpty == true {
            FilesPanelNote(systemImage: "folder", Text("This folder is empty."))
        } else if let tree = browser.tree {
            ProjectFileTreeRows(
                store: store, browser: browser, tree: tree, project: project, shownFile: shownFile, scrollPlaces: scrollPlaces,
                onShowFile: onShowFile, onKeepFileOpen: onKeepFileOpen)
        }
    }

    private func disconnectedNote(_ destination: String) -> some View {
        FilesPanelNoteWithAction(
            systemImage: "network.slash", text: Text("\(destination) is disconnected. Connect to see its files."),
            actionTitle: "Connect"
        ) {
            store.connectHost(destination)
        }
    }
}
