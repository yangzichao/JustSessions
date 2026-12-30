import Foundation

struct SessionRecord: Encodable, Equatable {
    struct Match: Encodable, Equatable {
        let message: Int
        let text: String
    }

    let id: String
    let cli: String
    let title: String
    let project: String
    let host: String?
    let lastActivity: Date
    let running: Bool?
    let current: Bool
    let archived: Bool
    var match: Match?

    init(_ session: CatalogedSession, match: SessionMessageMatch? = nil) {
        let conversation = session.conversation
        id = conversation.sessionID
        cli = conversation.provider.commandLineName
        title = session.title
        project = conversation.projectPath
        host = conversation.host.sshDestination
        lastActivity = conversation.updatedAt
        running = session.isRunning
        current = session.isCurrent
        archived = session.isArchived
        self.match = match.map { Match(message: $0.entryID, text: $0.snippet.text) }
    }
}

struct SessionListDocument: Encodable {
    let note = SessionCommandJSON.sessionTextNote
    let sessions: [SessionRecord]
    let sessionsLeftOut: Int
}
