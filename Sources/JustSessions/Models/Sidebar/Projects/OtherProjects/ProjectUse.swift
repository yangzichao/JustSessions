import Foundation

struct ProjectUse {
    let usedProjects: UsedProjects
    let displayNames: ProjectDisplayNames
    let projectPathsWithPinnedOrBookmarkedSessions: Set<String>
    let projectPathsWithOpenTabs: Set<String>

    func isUsed(_ project: ProjectConversationGroup) -> Bool {
        usedProjects.contains(project.projectPath) || hasUseBesidesRecordedUse(project)
    }

    func isListedOnlyByRecordedUse(_ project: ProjectConversationGroup) -> Bool {
        usedProjects.contains(project.projectPath) && !hasUseBesidesRecordedUse(project)
    }

    private func hasUseBesidesRecordedUse(_ project: ProjectConversationGroup) -> Bool {
        project.isPinned
            || !project.pendingNewSessions.isEmpty
            || projectPathsWithOpenTabs.contains(project.projectPath)
            || projectPathsWithPinnedOrBookmarkedSessions.contains(project.projectPath)
            || displayNames.hasCustomName(forProjectPath: project.projectPath)
    }
}
