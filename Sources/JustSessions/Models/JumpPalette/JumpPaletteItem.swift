import Foundation

struct JumpPaletteItem: Identifiable, Equatable {
    enum Target: Hashable {
        case tab(UUID)
        case conversation(String)
        case project(String)
    }

    let target: Target
    let title: String
    let provider: ConversationProvider?
    let projectName: String?
    let hostName: String?
    var status: SessionRunStatus?
    var lastActivity: Date?
    let searchableText: JumpPaletteSearchableText

    var id: Target { target }
}
