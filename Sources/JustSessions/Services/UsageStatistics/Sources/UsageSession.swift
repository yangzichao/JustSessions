/// Titles stay out of the ledger, which keeps a session's counts after the session is deleted.
struct UsageSession: Hashable, Sendable {
    let provider: ConversationProvider
    let host: SessionHost
    let conversationID: String
    let parentConversationID: String?
    var projectPath: String?
}

extension UsageSession {
    init(_ conversation: Conversation) {
        provider = conversation.provider
        host = conversation.host
        conversationID = conversation.id
        parentConversationID = conversation.parentID
        projectPath = conversation.projectPath
    }
}
