import SwiftUI

struct ProjectChangesList: View {
    let changes: ProjectChanges
    let host: SessionHost
    let selectedChangePath: String?
    let onSelect: (ProjectChange) -> Void
    let onError: @MainActor (String) -> Void

    @State private var scrollPlaceKeeper: ListScrollPlaceKeeper
    @FocusState private var isListFocused: Bool

    init(
        changes: ProjectChanges, host: SessionHost, selectedChangePath: String?, scrollPlaces: FilesPanelScrollPlaces,
        onSelect: @escaping (ProjectChange) -> Void, onError: @escaping @MainActor (String) -> Void
    ) {
        self.changes = changes
        self.host = host
        self.selectedChangePath = selectedChangePath
        self.onSelect = onSelect
        self.onError = onError
        _scrollPlaceKeeper = State(
            initialValue: ListScrollPlaceKeeper(list: .changesList, places: scrollPlaces, shownFilePath: selectedChangePath))
    }

    var body: some View {
        VStack(spacing: 0) {
            ProjectChangesSummary(changes: changes)
            if changes.changes.isEmpty {
                FilesPanelNote(systemImage: "checkmark.circle", Text("No changes since the last commit."))
                    .frame(maxHeight: .infinity)
            } else {
                rows
            }
        }
    }

    private var rows: some View {
        SidebarSelectionScrollView(isFocused: $isListFocused, onDismissSelection: {}) {
            LazyVStack(spacing: SidebarIndentGuide.rowSpacing) {
                ForEach(changes.changes) { change in
                    ProjectChangeRow(change: change, isSelected: change.path == selectedChangePath) {
                        isListFocused = true
                        onSelect(change)
                    } menuItems: {
                        if change.kind != .deleted {
                            ProjectFileMenuItems(item: fileReference(of: change), isFolder: false, onError: onError)
                        }
                    }
                }
                if changes.hasMoreChanges {
                    Text("Only the first \(ProjectChanges.shownChangeLimit) changes show.")
                        .font(ThemeFont.detail)
                        .foregroundStyle(ThemePalette.secondaryText)
                        .padding(.top, 6)
                }
            }
            .padding(.horizontal, 8)
            .padding(.top, 2)
            .padding(.bottom, 12)
            .background { EnclosingScrollViewProbe(follower: scrollPlaceKeeper) }
        }
        .revealsShownFile(selectedChangePath, unlessReturningToThePlaceIn: scrollPlaceKeeper)
        .accessibilityIdentifier("changes.list")
    }

    private func fileReference(of change: ProjectChange) -> ProjectFileReference {
        ProjectFileReference(
            host: host, path: (changes.repositoryPath as NSString).appendingPathComponent(change.path),
            projectPath: changes.repositoryPath)
    }
}
