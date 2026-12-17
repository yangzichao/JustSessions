import Foundation

struct CodexAdapter: ConversationAdapter {
    let codexDirectory: URL
    let deletionExecutableURL: URL?
    var provider: ConversationProvider { .codex }

    static var defaultCodexDirectory: URL {
        standardCodexDirectory()
    }

    static func standardCodexDirectory(
        environment: [String: String] = ProcessInfo.processInfo.environment,
        homeDirectory: String = NSHomeDirectory()
    ) -> URL {
        URL(fileURLWithPath: environment["CODEX_HOME"] ?? homeDirectory + "/.codex")
    }

    init(codexDirectory: URL = CodexAdapter.defaultCodexDirectory, deletionExecutableURL: URL? = nil) {
        self.codexDirectory = codexDirectory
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
