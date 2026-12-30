import Foundation

struct CodexAdapter: ConversationAdapter {
    let codexDirectory: URL
    let host: SessionHost
    let deletionExecutableURL: URL?
    var provider: ConversationProvider { .codex }
    var sessionLocations: [URL] { [CodexRolloutDirectory.sessionsDirectory(in: codexDirectory)] }

    static var defaultCodexDirectory: URL {
        standardCodexDirectory()
    }

    static func standardCodexDirectory(
        environment: [String: String] = ProcessInfo.processInfo.environment,
        homeDirectory: String = NSHomeDirectory()
    ) -> URL {
        URL(fileURLWithPath: environment["CODEX_HOME"] ?? homeDirectory + "/.codex")
    }

    init(codexDirectory: URL = CodexAdapter.defaultCodexDirectory, host: SessionHost = .thisMac, deletionExecutableURL: URL? = nil) {
        self.codexDirectory = codexDirectory
        self.host = host
        self.deletionExecutableURL = deletionExecutableURL
    }

    func discover(cancellation: ConversationDiscoveryCancellation) throws -> [Conversation] {
        try cancellation.checkCancellation()
        let index = CodexSessionIndex(codexDirectory: codexDirectory)
        let rollouts = try CodexRolloutDirectory(codexDirectory: codexDirectory, checkCancellation: cancellation.checkCancellation)
        let summaries = CodexSessionSummaries(of: rollouts, index: index, cancellation: cancellation)
        try cancellation.checkCancellation()
        summaries.forgetMissingFiles()
        return summaries.currentRolloutOfEachThread.map { summary in
            Conversation(
                provider: provider,
                sessionID: summary.head.sessionID,
                projectPath: summary.head.projectPath,
                suggestedTitle: summary.title,
                updatedAt: max(
                    index.entry(forSessionID: summary.head.sessionID)?.updatedAt ?? .distantPast,
                    ConversationMetadata.fileModificationDate(summary.file)),
                sourceFile: summary.file,
                host: host,
                parentSessionID: summary.head.spawn?.parentThreadID,
                model: summary.model
            )
        }
    }

    func arguments(for conversation: Conversation, action: ConversationAction) -> [String] {
        switch action {
        case .new: []
        case .resume: ["resume", conversation.sessionID]
        case .branch: ["fork", conversation.sessionID]
        }
    }

    func delete(_ conversation: Conversation) throws {
        try CodexConversationDeletion(
            codexDirectory: codexDirectory,
            executableURL: deletionExecutableURL
        ).delete(conversation)
    }
}
