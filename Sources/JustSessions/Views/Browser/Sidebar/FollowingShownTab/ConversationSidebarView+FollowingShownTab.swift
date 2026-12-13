import SwiftUI

extension ConversationSidebarView {
    func listRow(ofShownTab shownTab: TerminalSession) {
        dropSelections(besides: shownTab)
        let projectID = projectID(listing: shownTab)
        if !projectExpansion.isExpanded(projectID, whileSearching: false) {
            projectExpansion.expand([projectID])
        }
    }

    func listedRowID(of tab: TerminalSession) -> SidebarRowID? {
        let projectID = projectID(listing: tab)
        guard visibleProjectIDs.contains(projectID), let project = projects.first(where: { $0.id == projectID }), isExpanded(project)
        else { return nil }
        if project.pendingNewSessions.contains(where: { $0.terminalID == tab.id }) { return .pendingNewSession(id: tab.id) }
        guard let conversationID = tab.conversation?.id else { return .project(path: projectID) }
        guard store.conversation(withID: conversationID) != nil else { return nil }
        guard project.conversations.contains(where: { $0.id == conversationID }) else { return .project(path: projectID) }
        return listedSessionRows(of: project).conversationIDs.contains(conversationID) ? .conversation(id: conversationID) : nil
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
