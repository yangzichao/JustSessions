import Foundation

/// Deletes a Codex session through `codex delete`, which also drops it from Codex's own index.
struct CodexConversationDeletion {
    let codexDirectory: URL
    let executableURL: URL?
    let timeout: TimeInterval

    init(codexDirectory: URL, executableURL: URL? = nil, timeout: TimeInterval = 60) {
        self.codexDirectory = codexDirectory
        self.executableURL = executableURL
        self.timeout = timeout
    }

    func delete(_ conversation: Conversation) throws {
        let sourceFile = conversation.currentSourceFile.standardizedFileURL
        let sessionsDirectory = codexDirectory.appendingPathComponent("sessions").standardizedFileURL
        guard conversation.provider == .codex,
            ConversationMetadata.isValidSessionID(conversation.sessionID),
            CodexRolloutFileName.isRollout(sourceFile.lastPathComponent),
            sourceFile.resolvingSymlinksInPath().path.hasPrefix(sessionsDirectory.resolvingSymlinksInPath().path + "/")
        else { throw ConversationDeletionError.invalidSource }
        guard CodexRolloutFile.existsInEitherForm(sourceFile) else {
            throw ConversationDeletionError.missingSource
        }
        guard CodexRolloutHead(file: sourceFile)?.sessionID == conversation.sessionID else {
            throw ConversationDeletionError.invalidSource
        }

        let resolver = NativeCLICommandResolver()
        guard let executablePath = executableURL?.path ?? resolver.executablePath(named: "codex") else {
            throw NativeCLICommandError.missingExecutable("codex")
        }
        var environment = ProcessInfo.processInfo.environment
        environment["PATH"] = resolver.pathEnvironmentValue
        environment["CODEX_HOME"] = codexDirectory.path
        guard
            let result = BoundedProcessRunner.result(
                ofExecutable: executablePath,
                arguments: ["delete", "--force", conversation.sessionID],
                environment: environment,
                workingDirectory: codexDirectory,
                includesStandardError: true,
                timeout: timeout
            )
        else { throw ConversationDeletionError.codexDidNotFinish }
        let details = result.output.trimmingCharacters(in: .whitespacesAndNewlines)
        guard result.exitStatus == 0 else {
            if CodexRolloutDirectory(codexDirectory: codexDirectory, checkCancellation: {}).hasFork(ofThreadID: conversation.sessionID) {
                throw ConversationDeletionError.codexBranchesRemain
            }
            throw ConversationDeletionError.codexFailed(
                details.isEmpty ? AppLocalization.string("Exit code \(result.exitStatus)") : String(details.prefix(500)))
        }
        guard !CodexRolloutFile.existsInEitherForm(sourceFile) else {
            throw ConversationDeletionError.sourceStillPresent
        }
    }
}
