import Foundation

extension ConversationStore {
    func synchronizeTerminalTitles() {
        for session in terminalSessions {
            if let conversation = session.conversation,
                let current = conversationIndex.conversation(withID: conversation.id)
            {
                session.synchronize(
                    conversation: current,
                    displayTitle: titleWhileWaitingForUnlistedSession(of: session) ?? title(for: current)
                )
            }
        }
    }

    func applyChosenName(_ name: String, toSessionID sessionID: String, provider: ConversationProvider, shownIn tab: TerminalSession) {
        applySuggestedTitle(name, toSessionID: sessionID, provider: provider, on: tab.host)
        let matchingConversation = conversationIndex.conversation(
            withID: Conversation.id(provider: provider, sessionID: sessionID, host: tab.host))
        tab.updateDisplayTitle(matchingConversation.map(title(for:)) ?? name)
    }
}
