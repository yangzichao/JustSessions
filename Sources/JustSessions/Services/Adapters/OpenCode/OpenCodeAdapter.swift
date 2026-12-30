import Foundation

struct OpenCodeAdapter: ConversationAdapter {
    let databaseFile: URL
    let host: SessionHost
    let deletionExecutableURL: URL?
    var provider: ConversationProvider { .opencode }
    var sessionLocations: [URL] { [databaseFile] }

    /// `OPENCODE_DB` when it is an absolute path, or else `opencode.db` in `$XDG_DATA_HOME/opencode`
    /// (`~/.local/share/opencode`), as OpenCode's stable releases use.
    static func standardDatabaseFile(
        environment: [String: String] = ProcessInfo.processInfo.environment,
        homeDirectory: String = NSHomeDirectory()
    ) -> URL {
        if let configured = environment["OPENCODE_DB"], configured.hasPrefix("/") {
            return URL(fileURLWithPath: configured)
        }
        let dataHome = environment["XDG_DATA_HOME"].flatMap { $0.hasPrefix("/") ? $0 : nil } ?? homeDirectory + "/.local/share"
        return URL(fileURLWithPath: dataHome).appendingPathComponent("opencode/opencode.db")
    }

    init(
        databaseFile: URL = OpenCodeAdapter.standardDatabaseFile(), host: SessionHost = .thisMac, deletionExecutableURL: URL? = nil
    ) {
        self.databaseFile = databaseFile
        self.host = host
        self.deletionExecutableURL = deletionExecutableURL
    }

    func discover(cancellation: ConversationDiscoveryCancellation) throws -> [Conversation] {
        try cancellation.checkCancellation()
        let conversations = OpenCodeSQLiteReader.sessions(in: databaseFile).compactMap { session -> Conversation? in
            guard !cancellation.isCancelled,
                provider.isValidSessionID(session.sessionID), session.projectPath.hasPrefix("/"),
                session.parentSessionID.map(provider.isValidSessionID) != false
            else { return nil }
            return Conversation(
                provider: provider,
                sessionID: session.sessionID,
                projectPath: session.projectPath,
                suggestedTitle: ConversationMetadata.cleanTitle(
                    session.title.flatMap { Self.isPlaceholderTitle($0) ? nil : $0 },
                    fallback: ConversationMetadata.untitledConversationTitle
                ),
                updatedAt: session.updatedAt,
                sourceFile: databaseFile,
                host: host,
                parentSessionID: session.parentSessionID
            )
        }
        try cancellation.checkCancellation()
        return conversations
    }

    /// OpenCode titles a session `New session - <ISO 8601 time>` until it writes a title from the first prompt, and a
    /// child session created without a title `Child session - <ISO 8601 time>`, which it never retitles.
    static func isPlaceholderTitle(_ title: String) -> Bool {
        placeholderTitlePrefixes.contains { prefix in
            title.hasPrefix(prefix) && ConversationMetadata.date(String(title.dropFirst(prefix.count))) != nil
        }
    }

    private static let placeholderTitlePrefixes = ["New session - ", "Child session - "]

    /// OpenCode 2's TUI has no `--fork`, so a branch of an OpenCode 2 session starts it on its home screen, and the app's
    /// plugin forks the session there (`OpenCode2LiveSessionPlugin`). The database the session was listed from tells
    /// which OpenCode wrote it, on an SSH host its local copy.
    func arguments(for conversation: Conversation, action: ConversationAction) -> [String] {
        switch action {
        case .new: []
        case .resume: ["--session", conversation.sessionID]
        case .branch: Self.isOpenCode2Session(conversation) ? [] : ["--session", conversation.sessionID, "--fork"]
        }
    }

    func environment(for conversation: Conversation, action: ConversationAction) -> [String: String] {
        guard action == .branch, Self.isOpenCode2Session(conversation) else { return [:] }
        return [OpenCode2LiveSessionPlugin.branchFromSessionVariable: conversation.sessionID]
    }

    private static func isOpenCode2Session(_ conversation: Conversation) -> Bool {
        OpenCodeSchema.ofDatabase(at: conversation.sourceFile) == .sessionV2
    }

    func delete(_ conversation: Conversation) throws {
        try OpenCodeConversationDeletion(databaseFile: databaseFile, executableURL: deletionExecutableURL).delete(conversation)
    }
}
