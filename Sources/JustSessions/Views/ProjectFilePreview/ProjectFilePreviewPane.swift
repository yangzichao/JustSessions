import SwiftUI

struct ProjectFilePreviewPane<HeaderAccessory: View>: View {
    let store: ConversationStore
    let preview: ProjectFilePreviewModel
    @ViewBuilder let headerAccessory: () -> HeaderAccessory

    @AppStorage("filesPanelShowsMarkdownSource") private var showsMarkdownSource = false

    private var isMarkdown: Bool {
        if case .markdown = preview.content { true } else { false }
    }

    var body: some View {
        VStack(spacing: 0) {
            if let file = preview.file {
                ProjectFilePreviewHeader(store: store, file: file, preview: preview) {
                    if isMarkdown { ProjectFileMarkdownSourceToggle(showsSource: $showsMarkdownSource) }
                } trailingAccessory: {
                    headerAccessory()
                }
                ThemeDivider()
                if preview.content?.isTruncated == true { truncationNote }
                content
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ThemePalette.contentSurface)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("filePreview")
    }

    @ViewBuilder
    private var content: some View {
        switch preview.content {
        case .markdown(let markdown, let source, _):
            if showsMarkdownSource {
                ProjectFileTextPreview(text: source)
            } else {
                ProjectFileMarkdownPreview(markdown: markdown)
            }
        case .text(let text, _):
            ProjectFileTextPreview(text: text)
        case .code(let code, _):
            ProjectFileTextPreview(text: code.text, tokens: code.tokens)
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
