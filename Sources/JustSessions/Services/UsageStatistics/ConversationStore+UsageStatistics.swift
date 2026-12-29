extension ConversationStore {
    func countUsage() {
        usageStatistics.update(with: conversations + subagentConversations)
    }

    func countUsageInBackgroundIfDue() {
        let conversations = conversations + subagentConversations
        Task { [usageStatistics] in await usageStatistics.updateInBackgroundIfDue(with: conversations) }
    }
}
