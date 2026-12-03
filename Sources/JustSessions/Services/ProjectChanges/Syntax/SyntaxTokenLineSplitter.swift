import Foundation
import SyntaxTint

enum SyntaxTokenLineSplitter {
    static func tokensByLine(of lineTexts: [String], in language: SyntaxLanguage) -> [[SyntaxToken]] {
        let lineLengths = lineTexts.map(\.utf16.count)
        let lineStarts = lineLengths.reduce(into: [0]) { starts, length in starts.append(starts[starts.count - 1] + length + 1) }
        var tokensByLine = Array(repeating: [SyntaxToken](), count: lineTexts.count)
        for token in language.tokens(in: lineTexts.joined(separator: "\n")) {
            var lineIndex = TextLineStarts.indexOfLine(containing: token.range.location, lineStarts: lineStarts)
            while lineIndex < lineTexts.count, lineStarts[lineIndex] < NSMaxRange(token.range) {
                let lineStart = lineStarts[lineIndex]
                let start = max(token.range.location, lineStart)
                let end = min(NSMaxRange(token.range), lineStart + lineLengths[lineIndex])
                if start < end {
                    tokensByLine[lineIndex].append(
                        SyntaxToken(kind: token.kind, range: NSRange(location: start - lineStart, length: end - start)))
                }
                lineIndex += 1
            }
        }
        return tokensByLine
    }
}
