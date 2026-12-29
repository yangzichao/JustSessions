/// A subagent's usage counts for the session a person started, also when that session itself used nothing.
struct UsageSessionAncestry {
    struct StartedSession {
        let conversationID: String
        let provider: ConversationProvider
        let project: ProjectLocation?
    }

    private let sessionsByConversationID: [String: UsageSession]

    init(sessions: [Int64: UsageSession]) {
        sessionsByConversationID = Dictionary(sessions.values.map { ($0.conversationID, $0) }, uniquingKeysWith: { first, _ in first })
    }

    func startedSession(of session: UsageSession) -> StartedSession {
        var ancestor = session
        var visited: Set<String> = [session.conversationID]
        while let parentID = ancestor.parentConversationID, visited.insert(parentID).inserted {
            ancestor =
                sessionsByConversationID[parentID]
                ?? UsageSession(
                    provider: ancestor.provider, host: ancestor.host, conversationID: parentID, parentConversationID: nil,
                    projectPath: ancestor.projectPath)
        }
        return StartedSession(
            conversationID: ancestor.conversationID, provider: ancestor.provider,
            project: (ancestor.projectPath ?? session.projectPath).map { ProjectLocation(host: ancestor.host, path: $0) })
    }
}
