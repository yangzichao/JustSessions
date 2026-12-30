enum SessionCommandRequest: Equatable {
    case help
    case version
    case listSessions(SessionListRequest)
    case readSession(SessionReadRequest)
    case searchSessions(SessionSearchRequest)
}

struct SessionListRequest: Equatable {
    static let standardLimit = 20

    var scope = SessionCatalogScope()
    var onlyRunning = false
    var limit = standardLimit
    var printsJSON = false
}

struct SessionReadRequest: Equatable {
    enum Part: Equatable {
        case last(Int)
        case around(entryID: Int)
    }

    static let standardMessageCount = 20

    let sessionID: String
    var scope = SessionCatalogScope()
    var part = Part.last(standardMessageCount)
    var printsJSON = false
}

struct SessionSearchRequest: Equatable {
    static let standardLimit = 20

    let query: SessionMessageQuery
    var scope = SessionCatalogScope()
    var limit = standardLimit
    var printsJSON = false
}

struct SessionCatalogScope: Equatable {
    enum Projects: Equatable {
        case current
        case named(String)
        case all
    }

    var projects = Projects.current
    var provider: ConversationProvider?
    var includesArchived = false
}

struct SessionCommandUsageError: Error, Equatable {
    let message: String
}
