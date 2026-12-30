struct AskingSessions {
    private let conversationIDs: Set<String>

    init(among conversations: [Conversation], running: RunningAppSessions) {
        let parentIDs = Dictionary(
            conversations.compactMap { conversation in conversation.parentID.map { (conversation.id, $0) } },
            uniquingKeysWith: { first, _ in first })
        var conversationIDs: Set<String> = []
        for conversation in conversations where running.isCurrent(conversation) {
            var nextID: String? = conversation.id
            while let id = nextID, conversationIDs.insert(id).inserted { nextID = parentIDs[id] }
        }
        self.conversationIDs = conversationIDs
    }

    func contains(_ conversation: Conversation) -> Bool { conversationIDs.contains(conversation.id) }
}
