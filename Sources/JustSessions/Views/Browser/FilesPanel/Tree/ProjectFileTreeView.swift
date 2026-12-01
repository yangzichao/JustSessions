import SwiftUI

struct ProjectFileTreeView: View {
    let store: ConversationStore
    let browser: ProjectFileBrowser
    let shownFile: ProjectFileReference?
    let searchText: String
    let onShowFile: (ProjectFileReference) -> Void
    let onKeepFileOpen: (ProjectFileReference) -> Void

    var searcher = ProjectFileNameSearcher()
    @FocusState private var isListFocused: Bool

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
            rows(of: tree, in: project)
        }
    }

    private func rows(of tree: ProjectFileTree, in project: ProjectLocation) -> some View {
        let rows = tree.rows
        return SidebarSelectionScrollView(isFocused: $isListFocused, onDismissSelection: {}) {
            LazyVStack(spacing: SidebarIndentGuide.rowSpacing) {
                ForEach(rows) { row in
                    let file = ProjectFileReference(host: project.host, path: row.entry.path, projectPath: project.path)
                    ProjectFileRow(
                        entry: row.entry,
                        depth: row.depth,
                        isExpanded: row.isExpanded,
                        isSelected: !row.entry.isFolder && shownFile == file,
                        isLoading: row.entry.isFolder && browser.loadingFolders.contains(row.entry.path),
                        failure: browser.failures[row.entry.path],
                        onClick: { click(row.entry, file: file) },
                        onDoubleClick: { if !row.entry.isFolder { onKeepFileOpen(file) } }
                    ) {
                        ProjectFileMenuItems(item: file, isFolder: row.entry.isFolder, onError: store.showError)
                    }
                }
            }
            .padding(.horizontal, 8)
            .padding(.top, 4)
            .padding(.bottom, 12)
        }
        .revealsShownFile(shownFile?.path, isListed: rows.contains { $0.id == shownFile?.path })
    }

    private func click(_ entry: ProjectFileEntry, file: ProjectFileReference) {
        isListFocused = true
        if entry.isFolder {
            browser.toggleFolder(entry.path)
        } else {
            onShowFile(file)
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
