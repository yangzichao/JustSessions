struct CatalogedSession: Sendable, Equatable {
    let conversation: Conversation
    let title: String
    let isArchived: Bool
    let isRunning: Bool?
    let isCurrent: Bool
}
