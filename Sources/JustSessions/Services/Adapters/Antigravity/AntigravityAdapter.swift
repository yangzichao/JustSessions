import Foundation

struct AntigravityAdapter: ConversationAdapter {
    let configurationDirectory: URL
    let host: SessionHost
    var provider: ConversationProvider { .antigravity }
    var sessionLocations: [URL] { [conversationsDirectory] }
    private var conversationsDirectory: URL { configurationDirectory.appendingPathComponent("conversations") }

    static var defaultConfigurationDirectory: URL {
        URL(fileURLWithPath: NSHomeDirectory() + "/.gemini/antigravity-cli")
    }

    init(configurationDirectory: URL = AntigravityAdapter.defaultConfigurationDirectory, host: SessionHost = .thisMac) {
        self.configurationDirectory = configurationDirectory
        self.host = host
    }

    func discover(cancellation: ConversationDiscoveryCancellation) throws -> [Conversation] {
        try cancellation.checkCancellation()
        guard
            let files = try? FileManager.default.contentsOfDirectory(
                at: conversationsDirectory,
                includingPropertiesForKeys: [.contentModificationDateKey],
                options: [.skipsHiddenFiles]
            )
        else { return [] }

        let summaries = AntigravitySQLiteReader.summaries(
            at: configurationDirectory.appendingPathComponent("conversation_summaries.db")
        )
        let conversations = files.compactMap { file -> Conversation? in
            guard !cancellation.isCancelled,
                file.pathExtension == "db",
                ConversationMetadata.isValidSessionID(file.deletingPathExtension().lastPathComponent),
                let localSession = AntigravitySQLiteReader.localSession(at: file),
                localSession.sessionID == file.deletingPathExtension().lastPathComponent
            else { return nil }

            let summary = summaries[localSession.sessionID]
            let title = ConversationMetadata.cleanTitle(
                summary?.title.flatMap { $0.isEmpty ? nil : $0 }
                    ?? summary?.preview.flatMap { $0.isEmpty ? nil : $0 }
                    ?? localSession.firstPrompt,
                fallback: Self.fallbackTitle(forSessionID: localSession.sessionID)
            )
            let updatedAt = max(
                summary?.updatedAt ?? .distantPast,
                ConversationMetadata.fileModificationDate(file),
                ConversationMetadata.fileModificationDate(URL(fileURLWithPath: file.path + "-wal"))
            )
            return Conversation(
                provider: provider,
                sessionID: localSession.sessionID,
                projectPath: summary?.projectPath ?? localSession.projectPath,
                suggestedTitle: title,
                updatedAt: updatedAt,
                sourceFile: file,
                host: host,
                parentSessionID: summary?.parentConversationID.flatMap { $0 == localSession.sessionID ? nil : $0 }
            )
        }
        try cancellation.checkCancellation()
        return conversations
    }

    static func fallbackTitle(forSessionID sessionID: String) -> String {
        "Antigravity session \(shortened(sessionID: sessionID))"
    }

    static func shortened(sessionID: String) -> String { String(sessionID.prefix(8)) }

    func arguments(for conversation: Conversation, action: ConversationAction) -> [String] {
        switch action {
        case .new: []
        case .resume, .branch: ["--conversation", conversation.sessionID]
        }
    }

    func delete(_ conversation: Conversation) throws {
        try AntigravityConversationDeletion(configurationDirectory: configurationDirectory).delete(conversation)
    }
}
