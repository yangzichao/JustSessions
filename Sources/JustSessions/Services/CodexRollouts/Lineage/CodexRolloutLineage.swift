import Foundation

enum CodexRolloutLineage {
    struct Ancestor: Equatable, Sendable {
        let file: URL
        let threadID: String
        let byteCount: UInt64
    }

    static func ancestors(before base: CodexHistoryBase?, in directory: CodexRolloutDirectory) -> [Ancestor] {
        var ancestors: [Ancestor] = []
        var seenRolloutIDs: Set<String> = []
        var next = base
        while let base = next, seenRolloutIDs.insert(base.rolloutID.lowercased()).inserted,
            let file = directory.file(ofRolloutID: base.rolloutID),
            let head = CodexRolloutHead(file: file)
        {
            ancestors.append(Ancestor(file: file, threadID: head.sessionID, byteCount: base.endByteOffset))
            next = head.historyBase
        }
        return ancestors
    }
}
