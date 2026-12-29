enum UsageBreakdown: String, CaseIterable, Identifiable, Sendable {
    case provider
    case model
    case project
    case session
    case host

    var id: Self { self }
}

enum UsageSubject: Hashable, Sendable {
    case provider(ConversationProvider)
    case model(String)
    case project(ProjectLocation)
    case unknownProject
    case session(conversationID: String, provider: ConversationProvider, project: ProjectLocation?)
    case host(SessionHost)

    var nameInOrderOfEquals: String {
        switch self {
        case .provider(let provider): provider.rawValue
        case .model(let name): name
        case .project(let project): project.copyablePath
        case .unknownProject: ""
        case .session(let conversationID, _, _): conversationID
        case .host(let host): host.displayName
        }
    }
}

struct UsageBreakdownRow: Identifiable, Equatable, Sendable {
    let subject: UsageSubject
    var amounts: UsageAmounts

    var id: UsageSubject { subject }
}
