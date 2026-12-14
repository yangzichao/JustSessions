import SwiftUI

struct ProjectFileDiffHeader: View {
    let store: ConversationStore
    let change: ProjectChange
    let file: ProjectFileReference
    let changesModel: ProjectChangesModel

    var body: some View {
        HStack(spacing: 6) {
            ProjectChangeKindBadge(kind: change.kind)
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: change.name)
                    .font(ThemeFont.callout.weight(.semibold))
                    .lineLimit(1)
                    .truncationMode(.middle)
                subtitle
                    .font(ThemeFont.detail)
                    .foregroundStyle(ThemePalette.secondaryText)
                    .lineLimit(1)
                    .truncationMode(.head)
            }
            .help(Text(verbatim: file.copyablePath))
            .accessibilityElement(children: .combine)
            Spacer(minLength: 4)
            actions
        }
        .padding(.leading, 12)
        .padding(.trailing, FilesPanelHeaderIconMetrics.trailingInsetBelowTitleBarButton)
        .padding(.vertical, 6)
    }

    private var subtitle: Text {
        if change.originalPath == nil, let folder = change.folder { return Text(verbatim: folder) }
        return ProjectChangeKindBadge.description(of: change.kind)
    }

    private var actions: some View {
        HStack(spacing: 0) {
            if change.kind != .deleted {
                FilesPanelHeaderFileMenu(file: file, onError: store.showError)
            }
            FilesPanelHeaderIconButton(systemImage: "xmark", label: "Close diff", action: changesModel.clearSelection)
        }
    }
}
