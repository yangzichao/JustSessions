import Foundation

enum UsageSourceFinder {
    /// Sessions before their subagents and older files before newer ones, so a response that a fork repeats is counted for
    /// the session it was first written to.
    static func sources(of conversations: [Conversation]) -> [UsageSource] {
        let codexConversations = conversations.filter { $0.provider == .codex }
        let sources =
            conversations.filter { $0.provider != .codex }.compactMap(source(of:))
            + Dictionary(grouping: codexConversations, by: \.host).values.flatMap(CodexUsageSourceFinder.sources(of:))
        return sources.sorted {
            let isSubagent = ($0.session.parentConversationID != nil, $1.session.parentConversationID != nil)
            if isSubagent.0 != isSubagent.1 { return isSubagent.1 }
            return ($0.createdAt, $0.key) < ($1.createdAt, $1.key)
        }
    }

    private static func source(of conversation: Conversation) -> UsageSource? {
        switch conversation.provider {
        case .claude: fileSource(of: conversation, format: .claude, file: conversation.sourceFile)
        case .pi: fileSource(of: conversation, format: .pi, file: conversation.sourceFile)
        case .kiro where KiroV3Session.isMessagesFile(conversation.sourceFile):
            fileSource(of: conversation, format: .kiroV3, file: conversation.sourceFile)
        case .kiro:
            fileSource(
                of: conversation, format: .kiroClassic,
                file: conversation.sourceFile.deletingPathExtension().appendingPathExtension("json"))
        case .antigravity: antigravitySource(of: conversation)
        case .opencode: openCodeSource(of: conversation)
        case .codex: nil
        }
    }

    private static func fileSource(of conversation: Conversation, format: UsageSource.Format, file: URL) -> UsageSource? {
        guard let status = FileStatus(of: file), status.isRegularFile else { return nil }
        return source(
            of: conversation, format: format, file: file, version: UsageSourceVersion(status), createdAt: status.creationDate)
    }

    private static func antigravitySource(of conversation: Conversation) -> UsageSource? {
        guard let status = FileStatus(of: conversation.sourceFile), status.isRegularFile else { return nil }
        var version = UsageSourceVersion(status)
        if let writeAheadLog = FileStatus(path: conversation.sourceFile.path + "-wal") {
            version = version.including(UsageSourceVersion(writeAheadLog))
        }
        return source(
            of: conversation, format: .antigravity, file: conversation.sourceFile, version: version, createdAt: status.creationDate)
    }

    /// Every OpenCode session is in one database, which changes with any of them.
    private static func openCodeSource(of conversation: Conversation) -> UsageSource {
        source(
            of: conversation, format: .openCode, file: conversation.sourceFile,
            version: UsageSourceVersion(byteCount: 0, modifiedAt: conversation.updatedAt.timeIntervalSince1970),
            createdAt: conversation.updatedAt)
    }

    /// A forked Claude Code session keeps copies of its parent's subagent files, under the same agent ids.
    private static func source(
        of conversation: Conversation, format: UsageSource.Format, file: URL, version: UsageSourceVersion, createdAt: Date
    ) -> UsageSource {
        UsageSource(
            key: [conversation.id, conversation.parentSessionID].compactMap { $0 }.joined(separator: "<"),
            session: UsageSession(conversation), sessionID: conversation.sessionID, format: format, file: file,
            version: version, createdAt: createdAt)
    }
}
