import CoreGraphics

enum MarkdownBlockHeightEstimate {
    private static let averageCharacterWidthPerPoint: CGFloat = 0.5
    private static let lineHeightPerPoint: CGFloat = 1.2
    private static let lineSpacing: CGFloat = 4
    private static let codeHeaderAndPadding: CGFloat = 58
    private static let tableCellPadding: CGFloat = 18
    private static let dividerHeight: CGFloat = 9

    static func height(of block: TranscriptMarkdownBlock, columnWidth: CGFloat, fontSize: CGFloat) -> CGFloat {
        switch block.content {
        case .text(let text, let headingLevel):
            let textSize = headingLevel.map { TranscriptMarkdownBlockMetrics.headingFontSize($0, readingFontSize: fontSize) } ?? fontSize
            return textHeight(characterCount: text.characters.count, width: columnWidth, fontSize: textSize)
        case .code(let code, _, _):
            let lineCount = code.utf8.reduce(1) { $1 == UInt8(ascii: "\n") ? $0 + 1 : $0 }
            return CGFloat(lineCount) * lineHeight(fontSize: fontSize) + codeHeaderAndPadding
        case .table(let table):
            return table.rows.reduce(0) { height, row in
                let cellWidth = columnWidth / CGFloat(max(1, row.cells.count))
                let longestCell = row.cells.map(\.characters.count).max() ?? 0
                return height + textHeight(characterCount: longestCell, width: cellWidth, fontSize: fontSize) + tableCellPadding
            }
        case .divider:
            return dividerHeight
        }
    }

    private static func textHeight(characterCount: Int, width: CGFloat, fontSize: CGFloat) -> CGFloat {
        let charactersPerLine = max(1, width / (fontSize * averageCharacterWidthPerPoint))
        return max(1, (CGFloat(characterCount) / charactersPerLine).rounded(.up)) * lineHeight(fontSize: fontSize)
    }

    private static func lineHeight(fontSize: CGFloat) -> CGFloat {
        fontSize * lineHeightPerPoint + lineSpacing
    }
}
