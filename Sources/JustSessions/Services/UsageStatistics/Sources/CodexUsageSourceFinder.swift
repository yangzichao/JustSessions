import Foundation

/// A thread has a rollout for each time it was reverted, and archived threads aren't listed, so usage is read from every
/// rollout of the folder the listed sessions are in.
enum CodexUsageSourceFinder {
    static func sources(of conversationsOnOneHost: [Conversation]) -> [UsageSource] {
        guard let host = conversationsOnOneHost.first?.host,
            let rollouts = conversationsOnOneHost.lazy.compactMap({ CodexRolloutDirectory(containing: $0.sourceFile) }).first
        else { return [] }
        let sessionsByID = Dictionary(
            conversationsOnOneHost.map { ($0.id, UsageSession($0)) }, uniquingKeysWith: { first, _ in first })
        return (rollouts.sessionFiles + rollouts.archivedSessionFiles).compactMap { file in
            guard let name = CodexRolloutFileName(file.lastPathComponent), let status = FileStatus(of: file) else { return nil }
            let conversationID = Conversation.id(provider: .codex, sessionID: name.threadID, host: host)
            return UsageSource(
                key: Conversation.id(provider: .codex, sessionID: name.rolloutID, host: host),
                session: sessionsByID[conversationID]
                    ?? UsageSession(
                        provider: .codex, host: host, conversationID: conversationID, parentConversationID: nil, projectPath: nil),
                sessionID: name.threadID, format: .codex, file: file, version: UsageSourceVersion(status),
                createdAt: status.creationDate)
        }
    }
}
