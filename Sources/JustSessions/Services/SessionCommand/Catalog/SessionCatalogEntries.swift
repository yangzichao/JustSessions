import Foundation

struct SessionCatalogEntries {
    private let conversations: [Conversation]
    private let askingSessions: AskingSessions
    let running: RunningAppSessions
    private let customizations: SessionCatalogCustomizations

    init(conversations: [Conversation], running: RunningAppSessions, customizations: SessionCatalogCustomizations) {
        self.conversations = conversations.filter { !$0.isSubagent }
        askingSessions = AskingSessions(among: conversations, running: running)
        self.running = running
        self.customizations = customizations
    }

    func currentProject(workingDirectory: String, homeDirectory: String) -> ProjectLocation {
        let workingProject = ProjectLocation(host: .thisMac, path: workingDirectory)
        let projectKeys = Set(conversations.lazy.filter { $0.host == .thisMac }.map(\.projectDirectoryKey))
        let homeKey = ProjectLocation(host: .thisMac, path: homeDirectory).key
        let key =
            Self.projectKey(holding: workingProject.key, among: projectKeys, below: homeKey)
            ?? conversations.first(where: askingSessions.contains)?.projectDirectoryKey
            ?? workingProject.key
        return ProjectLocation(key: key)
    }

    func sessions(inProjectWithKey projectKey: String?, includingArchived includesArchived: Bool) -> [CatalogedSession] {
        conversations
            .filter { projectKey == nil || $0.projectDirectoryKey == projectKey }
            .map { conversation in
                CatalogedSession(
                    conversation: conversation, title: customizations.titles.title(for: conversation),
                    isArchived: customizations.archivedSessions.isArchived(conversationID: conversation.id),
                    isRunning: running.isRunning(conversation), isCurrent: askingSessions.contains(conversation))
            }
            .filter { includesArchived || !$0.isArchived }
            .sorted {
                ($0.conversation.updatedAt, $0.conversation.id) > ($1.conversation.updatedAt, $1.conversation.id)
            }
    }

    private static func projectKey(holding folder: String, among projectKeys: Set<String>, below homeFolder: String) -> String? {
        var folder = folder
        if projectKeys.contains(folder) { return folder }
        while true {
            folder = (folder as NSString).deletingLastPathComponent
            guard folder != homeFolder, folder != "/", !folder.isEmpty else { return nil }
            if projectKeys.contains(folder) { return folder }
        }
    }
}
