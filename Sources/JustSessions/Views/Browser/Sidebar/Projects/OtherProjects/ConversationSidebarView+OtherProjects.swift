import SwiftUI

extension ConversationSidebarView {
    var projectUseForOtherProjects: ProjectUse? {
        guard !isSearching, statusFilter == .all,
            projects.count > OtherProjectsSplit.mostProjectsListedWithoutOtherProjects
        else { return nil }
        return store.projectUse
    }

    func showsOtherProjects(on host: SessionHost) -> Bool {
        otherProjectsExpansion.isExpanded(on: host)
    }

    func visibleProjects(in section: HostProjectSection) -> [ProjectConversationGroup] {
        section.visibleProjects(showingOtherProjects: showsOtherProjects(on: section.host))
    }

    var shownConversationID: String? {
        sessionSelection.onlySelectedConversationID ?? store.selectedTerminal?.conversation?.id
    }

    func revealOtherProjects(holdingTheShownConversation conversationID: String?) {
        guard let conversationID, let projectPath = store.conversation(withID: conversationID)?.projectDirectoryKey,
            let section = hostSections.first(where: { section in section.otherProjects.contains { $0.id == projectPath } })
        else { return }
        otherProjectsExpansion.expand(on: section.host)
    }

    func moveProjects(_ projectIDs: Set<String>, _ move: OtherProjectsMove) {
        switch move {
        case .outOfOtherProjects:
            let firstMovedProjectID = visibleProjectIDs.first(where: projectIDs.contains)
            store.markProjectsUsed(projectIDs)
            if projectIDs.count == 1, let firstMovedProjectID { projectSelection.selectOnly(firstMovedProjectID) }
            projectToReveal = firstMovedProjectID
        case .intoOtherProjects:
            store.forgetUsedProjects(projectIDs)
        }
    }

    func revealProjectMovedOutOfOtherProjects(from earlier: OtherProjectsMembership, to current: OtherProjectsMembership) {
        guard let movedOutProjectID = current.firstProjectMovedOut(since: earlier) else { return }
        projectToReveal = movedOutProjectID
    }

    func revealOtherProjectsForTheTourWhenNoListedProjectHasSessions() {
        guard onboardingTourProjectID == nil,
            let section = hostSections.first(where: { section in section.otherProjects.contains { !$0.conversations.isEmpty } })
        else { return }
        otherProjectsExpansion.expand(on: section.host)
    }
}

struct OtherProjectsShownSessionReveal: ViewModifier {
    struct Trigger: Equatable {
        let shownConversationID: String?
        let listsOtherProjects: Bool
    }

    let trigger: () -> Trigger
    let reveal: (String?) -> Void

    func body(content: Content) -> some View {
        content.onChange(of: trigger(), initial: true) { _, trigger in
            reveal(trigger.shownConversationID)
        }
    }
}
