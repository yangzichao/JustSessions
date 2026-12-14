import Foundation

struct TranscriptSelectableText {
    let key: TranscriptTextSelectionKey
    let role: TranscriptTextCopyRole
    let text: String

    static func texts(of markdown: PreparedTranscriptMarkdown) -> [Self] {
        var texts: [Self] = []
        for block in markdown.blocks {
            for (text, role) in textsWithRoles(in: block) {
                texts.append(
                    Self(key: TranscriptTextSelectionKey(entryIndex: 0, segmentIndex: texts.count), role: role, text: text))
            }
        }
        return texts
    }

    private static func textsWithRoles(in block: TranscriptMarkdownBlock) -> [(String, TranscriptTextCopyRole)] {
        if case .table(let table) = block.content {
            return table.rows.enumerated().flatMap { rowIndex, row in
                row.cells.map { ($0.plainText, .tableCell(row: rowIndex)) }
            }
        }
        let role: TranscriptTextCopyRole = if case .code = block.content { .paragraph } else { block.copyRole }
        return TranscriptSearchSegments.texts(in: block).map { ($0, role) }
    }
}
