import SwiftUI

struct SidebarProjectFilesView: View {
    let store: ConversationStore
    let browser: ProjectFileBrowser
    let shownFile: ProjectFileReference?
    let searchText: String
    let onChooseProject: (ProjectLocation) -> Void
    let onShowFile: (ProjectFileReference) -> Void

    var searcher = ProjectFileNameSearcher()
    @FocusState private var isListFocused: Bool

    private var isSearching: Bool {
        !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SidebarProjectFilesHeader(store: store, browser: browser, onChooseProject: onChooseProject)
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityIdentifier("sidebar.files")
    }

    @ViewBuilder
    private var content: some View {
        if let project = browser.project {
            if let destination = project.host.sshDestination, browser.isHostDisconnected {
                disconnectedNote(destination)
            } else if isSearching {
                SidebarProjectFileSearchResults(
                    project: project, query: searchText, shownFile: shownFile, searcher: searcher, onShowFile: onShowFile,
                    onError: store.showError)
            } else {
                tree(of: project)
            }
        } else {
            note(systemImage: "folder", Text("Choose a project above to see its files."))
        }
    }

    @ViewBuilder
    private func tree(of project: ProjectLocation) -> some View {
        if let failure = browser.rootFailure, browser.tree?.hasListedRoot != true {
            VStack(spacing: 10) {
                note(systemImage: "exclamationmark.triangle", Text(verbatim: failure))
                Button("Try again", action: browser.refresh)
                    .buttonStyle(ThemePlainButtonStyle(horizontalPadding: 6, verticalPadding: 4))
                    .font(ThemeFont.callout)
            }
            .frame(maxHeight: .infinity)
        } else if browser.isLoadingRoot || browser.tree?.hasListedRoot != true {
            ProgressView().controlSize(.small).frame(maxHeight: .infinity)
        } else if browser.tree?.isRootEmpty == true {
            note(systemImage: "folder", Text("This folder is empty."))
        } else if let tree = browser.tree {
            rows(of: tree, in: project)
        }
    }

    private func rows(of tree: ProjectFileTree, in project: ProjectLocation) -> some View {
        SidebarSelectionScrollView(isFocused: $isListFocused, onDismissSelection: {}) {
            LazyVStack(spacing: SidebarIndentGuide.rowSpacing) {
                ForEach(tree.rows) { row in
                    let file = ProjectFileReference(host: project.host, path: row.entry.path, projectPath: project.path)
                    SidebarProjectFileRow(
                        entry: row.entry,
                        depth: row.depth,
                        isExpanded: row.isExpanded,
                        isSelected: !row.entry.isFolder && shownFile == file,
                        isLoading: row.entry.isFolder && browser.loadingFolders.contains(row.entry.path),
                        failure: browser.failures[row.entry.path],
                        onClick: { click(row.entry, file: file) }
                    ) {
                        ProjectFileMenuItems(item: file, isFolder: row.entry.isFolder, onError: store.showError)
                    }
                }
            }
            .padding(.horizontal, 8)
            .padding(.top, 4)
            .padding(.bottom, 12)
        }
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
        VStack(spacing: 10) {
            note(systemImage: "network.slash", Text("\(destination) is disconnected. Connect to see its files."))
            Button("Connect") { store.connectHost(destination) }
                .buttonStyle(ThemePlainButtonStyle(horizontalPadding: 6, verticalPadding: 4))
                .font(ThemeFont.callout)
        }
        .frame(maxHeight: .infinity)
    }

    private func note(systemImage: String, _ text: Text) -> some View {
        VStack(spacing: 10) {
            Image(systemName: systemImage)
                .font(ThemeFont.glyph(.emptyState))
                .foregroundStyle(ThemePalette.tertiaryText)
            text
                .font(ThemeFont.callout)
                .foregroundStyle(ThemePalette.secondaryText)
                .multilineTextAlignment(.center)
        }
        .padding(16)
        .frame(maxWidth: .infinity)
    }
}
