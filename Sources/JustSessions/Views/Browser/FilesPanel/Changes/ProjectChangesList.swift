import SwiftUI

struct ProjectChangesList: View {
    let changes: ProjectChanges
    let host: SessionHost
    let selectedChangePath: String?
    let onSelect: (ProjectChange) -> Void
    let onError: @MainActor (String) -> Void

    @FocusState private var isListFocused: Bool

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
        }
        .revealsShownFile(selectedChangePath)
        .accessibilityIdentifier("changes.list")
    }

    private func fileReference(of change: ProjectChange) -> ProjectFileReference {
        ProjectFileReference(
            host: host, path: (changes.repositoryPath as NSString).appendingPathComponent(change.path),
            projectPath: changes.repositoryPath)
    }
}
