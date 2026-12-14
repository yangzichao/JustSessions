import SwiftUI

struct ProjectFileDiffPane: View {
    let store: ConversationStore
    let changesModel: ProjectChangesModel
    let scrollPlaces: FilesPanelScrollPlaces

    var body: some View {
        VStack(spacing: 0) {
            if let change = changesModel.selectedChange, let file = fileReference(of: change) {
                ProjectFileDiffHeader(store: store, change: change, file: file, changesModel: changesModel)
                ThemeDivider()
                if changesModel.diff?.isTruncated == true { truncationNote }
                content(for: change)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ThemePalette.contentSurface)
        .accessibilityIdentifier("changes.diff")
    }

    @ViewBuilder
    private func content(for change: ProjectChange) -> some View {
        if let diff = changesModel.diff {
            if diff.isBinary {
                FilesPanelNote(systemImage: "doc", Text("This binary file changed. It has no lines to show."))
            } else if diff.lines.isEmpty {
                FilesPanelNote(systemImage: "doc", Text("No lines changed."))
            } else {
                let place = FilesPanelScrollPlaces.Content.diff(changePath: change.path)
                ProjectFileDiffTextView(diff: diff, place: scrollPlaces[place]) { [scrollPlaces] in scrollPlaces[place] = $0 }
                    .id(change.path)
            }
        } else if let failure = changesModel.diffFailure {
            FilesPanelNoteWithAction(
                systemImage: "exclamationmark.triangle", text: Text(verbatim: failure), actionTitle: "Try again",
                action: changesModel.reloadDiff)
        } else {
            ProgressView().controlSize(.small)
        }
    }

    private var truncationNote: some View {
        Text("Only the first \(Int64(ProjectFileDiff.byteLimit).formatted(.byteCount(style: .file))) of this diff shows.")
            .font(ThemeFont.callout)
            .foregroundStyle(ThemePalette.secondaryText)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(ThemePalette.trackFill)
    }

    private func fileReference(of change: ProjectChange) -> ProjectFileReference? {
        guard let repositoryPath = changesModel.changes?.repositoryPath, let host = changesModel.project?.host else { return nil }
        return ProjectFileReference(
            host: host, path: (repositoryPath as NSString).appendingPathComponent(change.path), projectPath: repositoryPath)
    }
}
