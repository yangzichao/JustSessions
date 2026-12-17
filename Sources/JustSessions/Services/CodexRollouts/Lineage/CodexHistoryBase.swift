import Foundation

/// Where the history before a fork's, or a reverted thread's, own first line is: the start of an earlier rollout, up to
/// a byte offset in it as it is before compression.
struct CodexHistoryBase: Sendable, Codable, Equatable {
    let rolloutID: String
    let endByteOffset: UInt64

    init?(sessionMeta: [String: Any], ownRolloutID: String?) {
        guard let base = sessionMeta["history_base"] as? [String: Any],
            let rolloutID = base["thread_id"] as? String,
            ConversationMetadata.isValidSessionID(rolloutID),
            let endByteOffset = (base["end_byte_offset"] as? NSNumber)?.uint64Value, endByteOffset > 0,
            !Self.isHiddenFromAttachedThread(sessionMeta, base: base, ownRolloutID: ownRolloutID)
        else { return nil }
        self.rolloutID = rolloutID
        self.endByteOffset = endByteOffset
    }

    /// Codex starts an attached thread's history at the thread itself, unless a revert made its base a later part of
    /// the thread's own history (`forked_from_ordinal_exclusive` in Codex 0.178).
    private static func isHiddenFromAttachedThread(_ sessionMeta: [String: Any], base: [String: Any], ownRolloutID: String?) -> Bool {
        guard sessionMeta["attached_thread"] as? Bool == true,
            let parentThreadID = sessionMeta["forked_from_id"] as? String,
            let baseEnd = (base["end_ordinal_exclusive"] as? NSNumber)?.uint64Value
        else { return false }
        if let forkedFromEnd = (sessionMeta["forked_from_ordinal_exclusive"] as? NSNumber)?.uint64Value { return baseEnd <= forkedFromEnd }
        return base["thread_id"] as? String == parentThreadID || ownRolloutID == sessionMeta["id"] as? String
    }
}
