import SwiftUI

struct ProjectContextMenu: View {
    let store: ConversationStore
    let project: ProjectConversationGroup
    let onNewSession: (ConversationProvider) -> Void
    let onRename: () -> Void
    let otherProjectsMove: OtherProjectsMove?
    let onMoveOtherProjects: (OtherProjectsMove) -> Void
    let onDeleteSessions: () -> Void
    let onRemoveProjectAndDeleteSessions: () -> Void

    var body: some View {
        let deletionPlan = store.deletionPlan(for: project.id)

        ProjectFolderMenuItems(
            store: store,
            location: project.location,
            projectDisplayName: project.displayName,
            onNewSession: onNewSession
        )
        Button("Rename project…", systemImage: "pencil", action: onRename)
        Button(project.isPinned ? "Unpin project" : "Pin project", systemImage: project.isPinned ? "pin.slash" : "pin") {
            store.setPinned(!project.isPinned, projectPath: project.projectPath)
        }
        switch otherProjectsMove {
        case .outOfOtherProjects:
            Button("Move out of Other projects", systemImage: "tray.and.arrow.up") { onMoveOtherProjects(.outOfOtherProjects) }
        case .intoOtherProjects:
            Button("Move to Other projects", systemImage: "tray.and.arrow.down") { onMoveOtherProjects(.intoOtherProjects) }
        case nil:
            EmptyView()
        }
        Divider()
        Button("Archive project", systemImage: "archivebox") {
            store.removeProjectFromSidebar(project.id)
        }
        Divider()
        Button(
            "Delete all deletable sessions (\(deletionPlan.deletableConversations.count))…",
            systemImage: "trash",
            role: .destructive,
            action: onDeleteSessions
        )
        .disabled(!deletionPlan.hasDeletableConversations)
        Button(
            "Archive project and delete all sessions (\(deletionPlan.deletableConversations.count))…",
            systemImage: "trash",
            role: .destructive,
            action: onRemoveProjectAndDeleteSessions
        )
        .disabled(!deletionPlan.hasDeletableConversations)
    }
}
