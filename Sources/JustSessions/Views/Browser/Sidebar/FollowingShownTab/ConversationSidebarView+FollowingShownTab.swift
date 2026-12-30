import SwiftUI

extension ConversationSidebarView {
    func listRow(ofShownTab shownTab: TerminalSession) {
        dropSelections(besides: shownTab)
        expandProject(projectID(listing: shownTab))
    }

    func listRow(ofShownSession sessionID: String) {
        guard let conversation = store.conversation(withID: sessionID), !conversation.isSubagent else { return }
        expandProject(conversation.projectDirectoryKey)
    }

    func listedRowID(of tab: TerminalSession) -> SidebarRowID? {
        let projectID = projectID(listing: tab)
        guard let project = listedExpandedProject(projectID) else { return nil }
        if project.pendingNewSessions.contains(where: { $0.terminalID == tab.id }) { return .pendingNewSession(id: tab.id) }
        guard let conversationID = tab.conversation?.id else { return .project(path: projectID) }
        guard store.conversation(withID: conversationID) != nil else { return nil }
        return listedRowID(ofSession: conversationID, in: project)
    }

    func listedRowID(ofShownSession sessionID: String) -> SidebarRowID? {
        guard let conversation = store.conversation(withID: sessionID), !conversation.isSubagent,
            let project = listedExpandedProject(conversation.projectDirectoryKey)
        else { return nil }
        return listedRowID(ofSession: sessionID, in: project)
    }

    private func listedRowID(ofSession sessionID: String, in project: ProjectConversationGroup) -> SidebarRowID? {
        guard project.conversations.contains(where: { $0.id == sessionID }) else { return .project(path: project.id) }
        return listedSessionRows(of: project).conversationIDs.contains(sessionID) ? .conversation(id: sessionID) : nil
    }

    private func listedExpandedProject(_ projectID: String) -> ProjectConversationGroup? {
        guard visibleProjectIDs.contains(projectID) else { return nil }
        return projects.first { $0.id == projectID && isExpanded($0) }
    }

    private func expandProject(_ projectID: String) {
        if !projectExpansion.isExpanded(projectID, whileSearching: false) { projectExpansion.expand([projectID]) }
    }

    private func projectID(listing tab: TerminalSession) -> String {
        tab.conversation.flatMap { store.conversation(withID: $0.id) }?.projectDirectoryKey ?? tab.projectDirectoryKey
    }

    private func dropSelections(besides shownTab: TerminalSession) {
        if projectSelection.hasSelection { projectSelection.clear() }
        let onlySelectsShownTabsSession = shownTab.conversation.map { sessionSelection.onlySelectedConversationID == $0.id } ?? false
        if !sessionSelection.isEmpty, !onlySelectsShownTabsSession { sessionSelection.clear() }
    }
}
