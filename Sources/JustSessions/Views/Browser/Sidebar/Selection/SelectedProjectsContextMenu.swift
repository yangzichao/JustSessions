import SwiftUI

struct SelectedProjectsContextMenu: View {
    let store: ConversationStore
    let selectedProjectIDs: Set<String>
    let otherProjectsMove: (String) -> OtherProjectsMove?
    let onMoveProjects: (Set<String>, OtherProjectsMove) -> Void
    let onRemove: () -> Void
    let onRemoveAndDeleteSessions: () -> Void

    var body: some View {
        let deletableSessionCount = store.deletionPlan(forProjects: selectedProjectIDs).deletableConversations.count

        let movableOutOfOtherProjects = selectedProjectIDs.filter { otherProjectsMove($0) == .outOfOtherProjects }
        let movableIntoOtherProjects = selectedProjectIDs.filter { otherProjectsMove($0) == .intoOtherProjects }

        Text("\(selectedProjectIDs.count) projects selected")
        if !movableOutOfOtherProjects.isEmpty {
            Button("Move out of Other projects (\(movableOutOfOtherProjects.count))", systemImage: "tray.and.arrow.up") {
                onMoveProjects(movableOutOfOtherProjects, .outOfOtherProjects)
            }
        }
        if !movableIntoOtherProjects.isEmpty {
            Button("Move to Other projects (\(movableIntoOtherProjects.count))", systemImage: "tray.and.arrow.down") {
                onMoveProjects(movableIntoOtherProjects, .intoOtherProjects)
            }
        }
        Button("Archive \(selectedProjectIDs.count) projects", systemImage: "archivebox", action: onRemove)
        Divider()
        Button(
            "Archive \(selectedProjectIDs.count) projects and delete all sessions (\(deletableSessionCount))…",
            systemImage: "trash",
            role: .destructive,
            action: onRemoveAndDeleteSessions
        )
        .disabled(deletableSessionCount == 0)
    }
}
