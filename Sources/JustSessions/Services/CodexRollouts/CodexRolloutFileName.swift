import Foundation

/// `rollout-<time>-<thread id>.jsonl`. Reverting a thread starts another rollout for it, whose own id follows the
/// thread's: `rollout-<time>-<thread id>_<rollout id>.jsonl`. Codex compresses a rollout it hasn't used for a while to
/// the same name with `.zst` after it.
struct CodexRolloutFileName: Equatable, Sendable {
    static let prefix = "rollout-"
    static let plainSuffix = ".jsonl"
    static let compressedSuffix = ".jsonl.zst"
    private static let idLength = 36

    let threadID: String
    let rolloutID: String

    init?(_ name: String) {
        guard Self.isRollout(name) else { return nil }
        let suffix = name.hasSuffix(Self.compressedSuffix) ? Self.compressedSuffix : Self.plainSuffix
        let stem = name.dropLast(suffix.count)
        let lastID = String(stem.suffix(Self.idLength))
        guard ConversationMetadata.isValidSessionID(lastID) else { return nil }
        let beforeLastID = stem.dropLast(Self.idLength)
        guard beforeLastID.hasSuffix("_") else {
            threadID = lastID
            rolloutID = lastID
            return
        }
        let threadID = String(beforeLastID.dropLast().suffix(Self.idLength))
        guard ConversationMetadata.isValidSessionID(threadID) else { return nil }
        self.threadID = threadID
        rolloutID = lastID
    }

    var isOfRevertedThread: Bool { rolloutID != threadID }

    static func isRollout(_ name: String) -> Bool {
        name.hasPrefix(prefix) && (name.hasSuffix(plainSuffix) || name.hasSuffix(compressedSuffix))
    }
}
