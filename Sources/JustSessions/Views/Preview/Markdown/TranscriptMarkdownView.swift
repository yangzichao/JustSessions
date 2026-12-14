import SwiftUI

struct TranscriptMarkdownView: View {
    @Environment(\.transcriptReadingFontSize) private var fontSize
    private let markdown: PreparedTranscriptMarkdown

    init(text: String, prepared: PreparedTranscriptMarkdown?) {
        markdown = prepared ?? PreparedTranscriptMarkdown(text: text)
    }

    private var blocks: [TranscriptMarkdownBlock] { markdown.blocks }

    var body: some View {
        Group {
            if let paragraph = singleParagraph {
                TranscriptTextBlock(source: paragraph, style: TranscriptTextStyle(fontSize: fontSize))
            } else {
                VStack(alignment: .leading, spacing: TranscriptMarkdownBlockMetrics.spacing) {
                    ForEach(blocks) { block in
                        TranscriptMarkdownBlockRow(block: block, segmentIndex: markdown.segmentStarts[block.id] ?? 0)
                    }
                }
            }
        }
        .font(.system(size: fontSize))
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var singleParagraph: AttributedString? {
        guard blocks.count == 1, blocks[0].listDepth == 0, blocks[0].quoteDepth == 0,
            case .text(let text, nil) = blocks[0].content
        else { return nil }
        return text
    }
}
