import SwiftUI

struct ProjectFileMarkdownPreview: View {
    let markdown: PreparedTranscriptMarkdown

    @AppStorage(TranscriptReadingTextSize.userDefaultsKey) private var readingFontSize = TranscriptReadingTextSize.defaultSize
    @AppStorage(TranscriptReadingWidth.userDefaultsKey) private var readingWidth = TranscriptReadingWidth.readable
    @State private var textSelection = TranscriptTextSelectionCoordinator()
    @Environment(\.appTheme) private var appTheme
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        GeometryReader { viewport in
            let columnWidth = min(readingWidth.maximumColumnWidth, max(0, viewport.size.width - 2 * TranscriptColumnLayout.gutterWidth))
            ScrollView {
                TranscriptMarkdownView(text: "", prepared: markdown)
                    .frame(width: columnWidth, alignment: .leading)
                    .environment(\.transcriptColumnWidth, columnWidth)
                    .padding(.horizontal, TranscriptColumnLayout.gutterWidth)
                    .padding(.vertical, 20)
                    .frame(width: viewport.size.width)
            }
            .defaultScrollAnchor(.top)
        }
        .environment(\.transcriptReadingFontSize, TranscriptReadingTextSize.clamped(readingFontSize))
        .environment(\.transcriptTextColors, TranscriptTextColors(theme: appTheme, isDark: colorScheme == .dark))
        .environment(\.transcriptTextSelection, textSelection)
    }
}
