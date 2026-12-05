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
        .padding(.trailing, 6)
        .padding(.vertical, 6)
    }

    private var subtitle: Text {
        if change.originalPath == nil, let folder = change.folder { return Text(verbatim: folder) }
        return ProjectChangeKindBadge.description(of: change.kind)
    }

    private var actions: some View {
        HStack(spacing: 0) {
            iconButton("arrow.clockwise", label: "Reload diff", action: changesModel.reloadDiff)
            if change.kind != .deleted {
                Menu {
                    ProjectFileMenuItems(item: file, isFolder: false, onError: store.showError)
                } label: {
                    iconLabel("ellipsis")
                }
                .menuStyle(.button)
                .menuIndicator(.hidden)
                .buttonStyle(ThemePlainButtonStyle())
                .fixedSize()
                .helpTag("More actions")
                .accessibilityLabel("More actions")
            }
            iconButton("xmark", label: "Close diff", action: changesModel.clearSelection)
        }
        .foregroundStyle(ThemePalette.secondaryText)
    }

    private func iconButton(_ systemImage: String, label: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            iconLabel(systemImage)
        }
        .buttonStyle(ThemePlainButtonStyle())
        .helpTag(label)
        .accessibilityLabel(label)
    }

    private func iconLabel(_ systemImage: String) -> some View {
        Image(systemName: systemImage)
            .font(ThemeFont.glyph(.control))
            .frame(width: InterfaceScale.points(24), height: InterfaceScale.points(24))
            .contentShape(Rectangle())
    }
}
