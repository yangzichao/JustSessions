import Foundation

/// Codex refuses to delete a thread while a fork of it is left. A fork is always newer than its thread, and thread ids
/// are UUIDv7, whose text sorts by age.
enum CodexForkDeletionOrder {
    static func forksFirst(_ conversations: [Conversation]) -> [Conversation] {
        var ordered = conversations
        let codexPositions = conversations.indices.filter { conversations[$0].provider == .codex }
        let newestFirst = codexPositions.map { conversations[$0] }.sorted { $0.sessionID.lowercased() > $1.sessionID.lowercased() }
        for (position, conversation) in zip(codexPositions, newestFirst) { ordered[position] = conversation }
        return ordered
    }
}
