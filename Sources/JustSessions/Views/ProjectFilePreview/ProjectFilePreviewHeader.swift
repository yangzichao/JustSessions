import SwiftUI

struct ProjectFilePreviewHeader: View {
    let store: ConversationStore
    let file: ProjectFileReference
    let preview: ProjectFilePreviewModel

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: ProjectFileIcon.systemImage(forFileNamed: file.name))
                .font(ThemeFont.glyph(.badge, weight: .medium))
                .foregroundStyle(ThemePalette.secondaryText)
                .frame(width: InterfaceScale.points(34), height: InterfaceScale.points(34))
                .background(ThemePalette.trackFill, in: RoundedRectangle(.card))
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: file.name)
                    .font(ThemeFont.title)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .textSelection(.enabled)
                HStack(spacing: 5) {
                    Text(verbatim: store.projectDisplayName(forProjectPath: ProjectLocation(host: file.host, path: file.projectPath).key))
                    Text(verbatim: "·")
                    Text(verbatim: file.relativePath)
                        .truncationMode(.head)
                    if let destination = file.host.sshDestination {
                        Text(verbatim: "·")
                        Text(verbatim: destination)
                    }
                }
                .font(ThemeFont.callout)
                .foregroundStyle(ThemePalette.secondaryText)
                .lineLimit(1)
            }
            Spacer(minLength: 8)
            actions
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 16)
    }

    private var actions: some View {
        HStack(spacing: 4) {
            Button {
                preview.reload()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .frame(width: InterfaceScale.points(26), height: InterfaceScale.points(26))
                    .contentShape(Rectangle())
            }
            .buttonStyle(ThemePlainButtonStyle())
            .disabled(preview.isLoading)
            .help("Reload file")
            .accessibilityLabel("Reload file")

            Menu {
                ProjectFileMenuItems(item: file, isFolder: false, onError: store.showError)
            } label: {
                Image(systemName: "ellipsis")
                    .frame(width: InterfaceScale.points(26), height: InterfaceScale.points(26))
                    .contentShape(Rectangle())
            }
            .menuStyle(.button)
            .menuIndicator(.hidden)
            .buttonStyle(ThemePlainButtonStyle())
            .fixedSize()
            .help("More actions")
            .accessibilityLabel("More actions")
        }
        .foregroundStyle(ThemePalette.secondaryText)
    }
}
