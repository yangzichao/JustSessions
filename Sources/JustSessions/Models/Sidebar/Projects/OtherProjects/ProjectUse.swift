import Foundation

struct ProjectUse {
    let usedProjects: UsedProjects
    let displayNames: ProjectDisplayNames
    let projectPathsWithPinnedOrBookmarkedSessions: Set<String>
    let projectPathsWithOpenTabs: Set<String>

    func isUsed(_ project: ProjectConversationGroup) -> Bool {
        project.isPinned
            || !project.pendingNewSessions.isEmpty
            || usedProjects.contains(project.projectPath)
            || projectPathsWithOpenTabs.contains(project.projectPath)
            || projectPathsWithPinnedOrBookmarkedSessions.contains(project.projectPath)
            || displayNames.hasCustomName(forProjectPath: project.projectPath)
    }
}
