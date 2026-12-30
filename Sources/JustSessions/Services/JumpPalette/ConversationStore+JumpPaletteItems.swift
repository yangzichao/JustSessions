import Foundation

extension ConversationStore {
    func jumpPaletteItems() -> JumpPaletteItems {
        var projectNames = JumpPaletteProjectNames(store: self)
        let tabsOnScreen = terminalIDsOnScreen
        let tabs = tabsByLastSelected + otherWindowStores.flatMap(\.tabsByLastSelected)
        let tabItems = tabs.map { jumpPaletteItem(for: $0, projectNames: &projectNames) }
        let conversationIDsWithTab = Set(tabs.compactMap { $0.conversation?.id })
        let sessionItems =
            sidebarConversations
            .filter { !conversationIDsWithTab.contains($0.id) && !archivedSessions.isArchived(conversationID: $0.id) }
            .sorted { $0.updatedAt > $1.updatedAt }
            .map { jumpPaletteItem(for: $0, projectNames: &projectNames) }

        let waitingTargets = notificationBellEntries.map(\.source.jumpPaletteTarget)
        let isWaiting = Set(waitingTargets)
        let itemsByTarget = Dictionary((tabItems + sessionItems).map { ($0.target, $0) }, uniquingKeysWith: { first, _ in first })
        let isOnScreen = Set(tabsOnScreen.map(JumpPaletteItem.Target.tab))
        return JumpPaletteItems(
            waitingForYou: waitingTargets.compactMap { itemsByTarget[$0] },
            openTabs: tabItems.filter { !isWaiting.contains($0.target) && !isOnScreen.contains($0.target) },
            tabsOnScreen: tabItems.filter { isOnScreen.contains($0.target) },
            sessions: sessionItems.filter { !isWaiting.contains($0.target) },
            projects: sidebarProjectGroups.filter(\.canStartNewSession).map(jumpPaletteItem)
        )
    }

    private var tabsByLastSelected: [TerminalSession] {
        let tabsByID = Dictionary(uniqueKeysWithValues: terminalSessions.map { ($0.id, $0) })
        let selectedBefore = tabIDsByLastSelected.compactMap { tabsByID[$0] }
        let selectedIDs = Set(selectedBefore.map(\.id))
        return selectedBefore + terminalSessions.filter { !selectedIDs.contains($0.id) }
    }

    private func jumpPaletteItem(for tab: TerminalSession, projectNames: inout JumpPaletteProjectNames) -> JumpPaletteItem {
        let projectName = projectNames.name(ofProjectAt: tab.projectDirectoryKey)
        return JumpPaletteItem(
            target: .tab(tab.id),
            title: tab.displayTitle,
            provider: tab.provider,
            projectName: projectName,
            hostName: tab.host.sshDestination,
            status: tab.runStatus,
            searchableText: JumpPaletteSearchableText(
                title: tab.displayTitle, projectName: projectName,
                details: [
                    tab.provider?.rawValue, tab.host.sshDestination, tab.projectPath, tab.conversation?.sessionID,
                ].compactMap { $0 })
        )
    }

    private func jumpPaletteItem(for conversation: Conversation, projectNames: inout JumpPaletteProjectNames) -> JumpPaletteItem {
        let projectName = projectNames.name(ofProjectAt: conversation.projectDirectoryKey)
        let title = title(for: conversation)
        return JumpPaletteItem(
            target: .conversation(conversation.id),
            title: title,
            provider: conversation.provider,
            projectName: projectName,
            hostName: conversation.host.sshDestination,
            status: isRunningInTmux(conversation) ? detachedCLIStatus(of: conversation) : nil,
            lastActivity: conversation.updatedAt,
            searchableText: JumpPaletteSearchableText(
                title: title, projectName: projectName,
                details: [
                    conversation.provider.rawValue, conversation.host.sshDestination, conversation.projectPath, conversation.sessionID,
                ].compactMap { $0 })
        )
    }

    private func jumpPaletteItem(for project: ProjectConversationGroup) -> JumpPaletteItem {
        JumpPaletteItem(
            target: .project(project.projectPath),
            title: project.displayName,
            provider: nil,
            projectName: nil,
            hostName: project.host.sshDestination,
            searchableText: JumpPaletteSearchableText(
                title: project.displayName, projectName: "",
                details: [project.host.sshDestination, project.location.path].compactMap { $0 })
        )
    }
}

@MainActor
private struct JumpPaletteProjectNames {
    let store: ConversationStore
    private var namesByPath: [String: String] = [:]

    init(store: ConversationStore) {
        self.store = store
    }

    mutating func name(ofProjectAt path: String) -> String {
        if let name = namesByPath[path] { return name }
        let name = store.projectDisplayName(forProjectPath: path)
        namesByPath[path] = name
        return name
    }
}

extension SessionAttentionSource {
    fileprivate var jumpPaletteTarget: JumpPaletteItem.Target {
        switch self {
        case .tab(let id, _): .tab(id)
        case .detachedTmux(let conversationID): .conversation(conversationID)
        }
    }
}
