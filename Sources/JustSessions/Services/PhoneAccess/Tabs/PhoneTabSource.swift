import Foundation

struct PhoneTabSource: Equatable {
    let id: UUID
    let title: String
    let provider: ConversationProvider?
    let projectDirectoryKey: String
    let tmuxSessionName: String?
    let runStatus: SessionRunStatus
}

extension PhoneTabSource {
    @MainActor
    init(_ tab: TerminalSession) {
        self.init(
            id: tab.id,
            title: tab.displayTitle,
            provider: tab.provider,
            projectDirectoryKey: tab.projectDirectoryKey,
            tmuxSessionName: tab.tmuxSessionName,
            runStatus: tab.runStatus
        )
    }
}
