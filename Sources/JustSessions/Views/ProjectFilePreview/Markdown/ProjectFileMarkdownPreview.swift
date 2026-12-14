import SwiftUI

struct ProjectFileMarkdownPreview: View {
    let markdown: PreparedTranscriptMarkdown
    var place: FilesPanelScrollPlace?
    var recordPlace: (FilesPanelScrollPlace) -> Void = { _ in }

    @AppStorage(TranscriptReadingTextSize.userDefaultsKey) private var readingFontSize = TranscriptReadingTextSize.defaultSize
    @AppStorage(TranscriptReadingWidth.userDefaultsKey) private var readingWidth = TranscriptReadingWidth.readable
    @State private var textSelection = TranscriptTextSelectionCoordinator()
    @Environment(\.appTheme) private var appTheme
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let fontSize = TranscriptReadingTextSize.clamped(readingFontSize)
        GeometryReader { viewport in
            let columnWidth = min(readingWidth.maximumColumnWidth, max(0, viewport.size.width - 2 * TranscriptColumnLayout.gutterWidth))
            ScrollView {
                MarkdownNearbyBlocksColumn(
                    markdown: markdown, columnWidth: columnWidth, viewportHeight: viewport.size.height, fontSize: fontSize,
                    place: place, recordPlace: recordPlace
                )
                .font(.system(size: fontSize))
                .padding(.horizontal, TranscriptColumnLayout.gutterWidth)
                .padding(.vertical, 20)
                .frame(width: viewport.size.width)
            }
            .defaultScrollAnchor(.top)
        }
        .environment(\.transcriptReadingFontSize, fontSize)
        .environment(\.transcriptTextColors, TranscriptTextColors(theme: appTheme, isDark: colorScheme == .dark))
        .environment(\.transcriptTextSelection, textSelection)
        .onChange(of: markdown, initial: true) { _, newMarkdown in
            textSelection.textIncludingUnbuiltBlocks = { TranscriptSelectableText.texts(of: newMarkdown) }
        }
    }
}
