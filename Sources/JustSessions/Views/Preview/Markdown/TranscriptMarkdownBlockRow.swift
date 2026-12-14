import SwiftUI

struct TranscriptMarkdownBlockRow: View {
    private static let quoteBarWidth: CGFloat = 3
    private static let listMarkerMinimumWidth: CGFloat = 18
    private static let spacingAfterQuoteBarOrListMarker: CGFloat = 10
    private static let indentationPerNestedListLevel: CGFloat = 20

    let block: TranscriptMarkdownBlock
    let segmentIndex: Int
    @Environment(\.transcriptReadingFontSize) private var fontSize

    var body: some View {
        HStack(alignment: .top, spacing: Self.spacingAfterQuoteBarOrListMarker) {
            if block.quoteDepth > 0 {
                Capsule().fill(ThemePalette.hairline).frame(width: Self.quoteBarWidth)
            }
            if block.listDepth > 0 {
                Text(block.listMarker ?? "")
                    .foregroundStyle(ThemePalette.secondaryText)
                    .frame(minWidth: Self.listMarkerMinimumWidth, alignment: .trailing)
            }
            content
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.leading, nestedListIndentation)
    }

    @ViewBuilder
    private var content: some View {
        switch block.content {
        case .text(let text, let headingLevel):
            TranscriptTextBlock(
                source: text, segmentIndex: segmentIndex,
                style: TranscriptTextStyle(
                    fontSize: headingLevel.map { TranscriptMarkdownBlockMetrics.headingFontSize($0, readingFontSize: fontSize) }
                        ?? fontSize,
                    isSemibold: headingLevel != nil),
                copyRole: block.copyRole
            )
        case .code(let text, let language, let tokens):
            TranscriptCodeBlock(text: text, language: language, tokens: tokens, segmentIndex: segmentIndex)
        case .table(let table):
            TranscriptMarkdownTableView(table: table, segmentIndex: segmentIndex, indentation: contentIndentation)
        case .divider:
            ThemeDivider().padding(.vertical, 4)
        }
    }

    private var nestedListIndentation: CGFloat {
        CGFloat(max(0, block.listDepth - 1)) * Self.indentationPerNestedListLevel
    }

    private var contentIndentation: CGFloat {
        let quoteBarRoom = block.quoteDepth > 0 ? Self.quoteBarWidth + Self.spacingAfterQuoteBarOrListMarker : 0
        let listMarkerRoom = block.listDepth > 0 ? Self.listMarkerMinimumWidth + Self.spacingAfterQuoteBarOrListMarker : 0
        return quoteBarRoom + listMarkerRoom + nestedListIndentation
    }
}

extension TranscriptMarkdownBlock {
    var copyRole: TranscriptTextCopyRole {
        guard listDepth > 0 else { return .paragraph }
        let indentation = String(repeating: "  ", count: listDepth - 1)
        return .listItem(marker: indentation + (listMarker ?? " "))
    }
}
