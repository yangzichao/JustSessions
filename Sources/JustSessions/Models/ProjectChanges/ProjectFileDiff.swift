import Foundation
import SyntaxTint

struct ProjectFileDiff: Equatable, Sendable {
    enum Line: Equatable, Sendable {
        case hunk(String)
        case context(String)
        case added(String)
        case removed(String)
        /// Git's `\ No newline at end of file`.
        case note(String)
    }

    static let byteLimit = 1_000_000

    let lines: [Line]
    let isBinary: Bool
    let isTruncated: Bool
    var lineTextTokens: [[SyntaxToken]] = []

    static let empty = ProjectFileDiff(lines: [], isBinary: false, isTruncated: false)

    func textTokens(ofLine lineIndex: Int) -> [SyntaxToken] {
        lineTextTokens.indices.contains(lineIndex) ? lineTextTokens[lineIndex] : []
    }
}
