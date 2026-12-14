import SwiftUI

struct ProjectFileTreeRows: View {
    let store: ConversationStore
    let browser: ProjectFileBrowser
    let tree: ProjectFileTree
    let project: ProjectLocation
    let shownFile: ProjectFileReference?
    let onShowFile: (ProjectFileReference) -> Void
    let onKeepFileOpen: (ProjectFileReference) -> Void

    @State private var scrollPlaceKeeper: ListScrollPlaceKeeper
    @FocusState private var isListFocused: Bool

    init(
        store: ConversationStore, browser: ProjectFileBrowser, tree: ProjectFileTree, project: ProjectLocation,
        shownFile: ProjectFileReference?, scrollPlaces: FilesPanelScrollPlaces,
        onShowFile: @escaping (ProjectFileReference) -> Void, onKeepFileOpen: @escaping (ProjectFileReference) -> Void
    ) {
        self.store = store
        self.browser = browser
        self.tree = tree
        self.project = project
        self.shownFile = shownFile
        self.onShowFile = onShowFile
        self.onKeepFileOpen = onKeepFileOpen
        _scrollPlaceKeeper = State(
            initialValue: ListScrollPlaceKeeper(list: .fileList, places: scrollPlaces, shownFilePath: shownFile?.path))
    }

    var body: some View {
        let rows = tree.rows
        SidebarSelectionScrollView(isFocused: $isListFocused, onDismissSelection: {}) {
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
            .background { EnclosingScrollViewProbe(follower: scrollPlaceKeeper) }
        }
        .revealsShownFile(
            shownFile?.path, isListed: rows.contains { $0.id == shownFile?.path }, unlessReturningToThePlaceIn: scrollPlaceKeeper)
    }

    private func click(_ entry: ProjectFileEntry, file: ProjectFileReference) {
        isListFocused = true
        if entry.isFolder {
            browser.toggleFolder(entry.path)
        } else {
            onShowFile(file)
        }
    }
}
