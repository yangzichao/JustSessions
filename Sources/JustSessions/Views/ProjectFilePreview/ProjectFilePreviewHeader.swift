import SwiftUI

struct ProjectFilePreviewHeader<LeadingAccessory: View, TrailingAccessory: View>: View {
    let store: ConversationStore
    let file: ProjectFileReference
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
        .padding(.trailing, FilesPanelHeaderIconMetrics.trailingInsetBelowTitleBarButton)
        .padding(.vertical, 6)
    }

    private var actions: some View {
        HStack(spacing: 0) {
            leadingAccessory()
            FilesPanelHeaderFileMenu(file: file, onError: store.showError)
            trailingAccessory()
        }
    }
}
