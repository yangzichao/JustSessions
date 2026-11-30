import SwiftUI

struct SidebarProjectFileSearchResults: View {
    private struct SearchKey: Equatable {
        let query: String
        let project: ProjectLocation
    }

    let project: ProjectLocation
    let query: String
    let shownFile: ProjectFileReference?
    let searcher: ProjectFileNameSearcher
    let onShowFile: (ProjectFileReference) -> Void
    let onError: @MainActor (String) -> Void

    @State private var results: ProjectFileNameSearchResults?
    @State private var failure: String?
    @State private var isSearching = false
    @FocusState private var isListFocused: Bool

    static let typingPause: Duration = .milliseconds(250)

    var body: some View {
        SidebarSelectionScrollView(isFocused: $isListFocused, onDismissSelection: {}) {
            LazyVStack(alignment: .leading, spacing: SidebarIndentGuide.rowSpacing) {
                if let results, results.query == trimmedQuery {
                    ForEach(results.matches) { match in
                        row(for: match)
                    }
                    if results.hasMoreMatches {
                        note(
                            Text(
                                "Showing the first \(ProjectFileNameSearchResults.matchLimit) matches. Type more of the name to narrow them."
                            ))
                    }
                }
            }
            .padding(.horizontal, 8)
            .padding(.top, 4)
            .padding(.bottom, 12)
        }
        .overlay { emptyState }
        .task(id: SearchKey(query: trimmedQuery, project: project)) { await search() }
        .accessibilityIdentifier("sidebar.files.searchResults")
    }

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func row(for match: ProjectFileEntry) -> some View {
        let file = ProjectFileReference(host: project.host, path: match.path, projectPath: project.path)
        let folder = ProjectFilePath.parent(of: file.relativePath)
        return Button {
            onShowFile(file)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: ProjectFileIcon.systemImage(forFileNamed: match.name))
                    .font(ThemeFont.glyph(.control))
                    .foregroundStyle(ThemePalette.secondaryText)
                    .frame(width: InterfaceScale.points(16))
                VStack(alignment: .leading, spacing: 1) {
                    Text(verbatim: match.name)
                        .font(ThemeFont.callout.weight(shownFile == file ? .medium : .regular))
                        .lineLimit(1)
                        .truncationMode(.middle)
                    if folder != "/" {
                        Text(verbatim: folder)
                            .font(ThemeFont.detail)
                            .foregroundStyle(ThemePalette.secondaryText)
                            .lineLimit(1)
                            .truncationMode(.head)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .contentShape(Rectangle())
            .sidebarRowHighlight(isSelected: shownFile == file)
        }
        .buttonStyle(ThemePlainButtonStyle(showsHover: false))
        .help(Text(verbatim: file.path))
        .accessibilityAddTraits(shownFile == file ? .isSelected : [])
        .contextMenu { ProjectFileMenuItems(item: file, isFolder: false, onError: onError) }
    }

    @ViewBuilder
    private var emptyState: some View {
        if let failure {
            note(Text(verbatim: failure))
        } else if isSearching, results?.query != trimmedQuery {
            ProgressView().controlSize(.small)
        } else if let results, results.query == trimmedQuery, results.matches.isEmpty {
            note(Text("No file names match."))
        }
    }

    private func note(_ text: Text) -> some View {
        text
            .font(ThemeFont.callout)
            .foregroundStyle(ThemePalette.secondaryText)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(16)
    }

    private func search() async {
        let query = trimmedQuery
        guard !query.isEmpty else { return }
        do { try await Task.sleep(for: Self.typingPause) } catch { return }
        failure = nil
        isSearching = true
        defer { isSearching = false }
        do {
            let foundResults = try await searcher.results(query, project)
            try Task.checkCancellation()
            results = foundResults
            failure = nil
        } catch is CancellationError {
        } catch {
            failure = error.localizedDescription
        }
    }
}
