import SwiftUI

struct ProjectFilePreviewHeader<LeadingAccessory: View, TrailingAccessory: View>: View {
    let store: ConversationStore
    let file: ProjectFileReference
    let preview: ProjectFilePreviewModel
    @ViewBuilder let leadingAccessory: () -> LeadingAccessory
    @ViewBuilder let trailingAccessory: () -> TrailingAccessory

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: ProjectFileIcon.systemImage(forFileNamed: file.name))
                .font(ThemeFont.glyph(.control))
                .foregroundStyle(ThemePalette.secondaryText)
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: file.name)
                    .font(ThemeFont.callout.weight(.semibold))
                    .lineLimit(1)
                    .truncationMode(.middle)
                if let folder = file.relativeFolder {
                    Text(verbatim: folder)
                        .font(ThemeFont.detail)
                        .foregroundStyle(ThemePalette.secondaryText)
                        .lineLimit(1)
                        .truncationMode(.head)
                }
            }
            .help(Text(verbatim: file.copyablePath))
            Spacer(minLength: 4)
            actions
        }
        .padding(.leading, 12)
        .padding(.trailing, 6)
        .padding(.vertical, 6)
    }

    private var actions: some View {
        HStack(spacing: 0) {
            leadingAccessory()
            iconButton("arrow.clockwise", label: "Reload file", action: preview.reload)
                .disabled(preview.isLoading)

            Menu {
                ProjectFileMenuItems(item: file, isFolder: false, onError: store.showError)
            } label: {
                iconLabel("ellipsis")
            }
            .menuStyle(.button)
            .menuIndicator(.hidden)
            .buttonStyle(ThemePlainButtonStyle())
            .fixedSize()
            .help("More actions")
            .accessibilityLabel("More actions")

            trailingAccessory()
        }
        .foregroundStyle(ThemePalette.secondaryText)
    }

    private func iconButton(_ systemImage: String, label: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            iconLabel(systemImage)
        }
        .buttonStyle(ThemePlainButtonStyle())
        .help(label)
        .accessibilityLabel(label)
    }

    private func iconLabel(_ systemImage: String) -> some View {
        Image(systemName: systemImage)
            .font(ThemeFont.glyph(.control))
            .frame(width: InterfaceScale.points(24), height: InterfaceScale.points(24))
            .contentShape(Rectangle())
    }
}
