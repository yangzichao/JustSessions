import SwiftUI

struct ProjectFilePreviewPane: View {
    let store: ConversationStore
    let preview: ProjectFilePreviewModel

    var body: some View {
        VStack(spacing: 0) {
            if let file = preview.file {
                ProjectFilePreviewHeader(store: store, file: file, preview: preview)
                ThemeDivider()
                if preview.content?.isTruncated == true { truncationNote }
                content
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ThemePalette.contentSurface)
        .accessibilityIdentifier("filePreview")
    }

    @ViewBuilder
    private var content: some View {
        switch preview.content {
        case .markdown(let markdown, _):
            ProjectFileMarkdownPreview(markdown: markdown)
        case .text(let text, _):
            ProjectFileTextPreview(text: text)
        case .image(let fileURL):
            ProjectFileImagePreview(fileURL: fileURL, readCount: preview.readCount)
                .id(fileURL)
        case .media(let media):
            ProjectFileMediaPreview(fileURL: media.fileURL, isAudioOnly: media.isAudioOnly)
                .id(media)
        case .quickLook(let fileURL):
            ProjectFileQuickLookPreview(fileURL: fileURL, readCount: preview.readCount)
        case .tooLargeToCopy(let byteCount):
            ContentUnavailableView {
                Label("Too large to preview", systemImage: "doc")
            } description: {
                Text(
                    "This file is \(byteCount.formatted(.byteCount(style: .file))). Files on an SSH host preview up to \(Int64(ProjectFilePreviewContent.remoteCopyByteLimit).formatted(.byteCount(style: .file)))."
                )
            }
        case nil:
            if let failure = preview.failure {
                VStack(spacing: 10) {
                    ContentUnavailableView(
                        "Could not read this file", systemImage: "exclamationmark.triangle", description: Text(verbatim: failure))
                    Button("Try again", action: preview.reload)
                        .buttonStyle(ThemePlainButtonStyle(horizontalPadding: 6, verticalPadding: 4))
                }
                .fixedSize(horizontal: false, vertical: true)
            } else {
                ProgressView().controlSize(.small)
            }
        }
    }

    private var truncationNote: some View {
        Text(
            "Only the first \(Int64(ProjectFilePreviewContent.textByteLimit).formatted(.byteCount(style: .file))) of this file shows."
        )
        .font(ThemeFont.callout)
        .foregroundStyle(ThemePalette.secondaryText)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(ThemePalette.trackFill)
    }
}
