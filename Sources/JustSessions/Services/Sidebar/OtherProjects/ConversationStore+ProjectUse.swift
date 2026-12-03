import Foundation

extension ConversationStore {
    var projectUse: ProjectUse {
        let usedSessionIDs = pinnedItems.pinnedConversationIDs + messageBookmarks.bookmarksByConversationID.keys
        return ProjectUse(
            usedProjects: usedProjects,
            displayNames: projectDisplayNames,
            projectPathsWithPinnedOrBookmarkedSessions: Set(usedSessionIDs.compactMap { conversation(withID: $0)?.projectDirectoryKey }),
            projectPathsWithOpenTabs: Set(terminalSessions.map(\.projectDirectoryKey))
        )
    }
}
