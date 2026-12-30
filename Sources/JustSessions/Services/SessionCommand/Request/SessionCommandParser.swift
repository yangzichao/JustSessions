enum SessionCommandParser {
    static let helpWords: Set<String> = ["--help", "-h", "help"]
    static let versionWords: Set<String> = ["--version"]

    static func request(from words: [String]) throws -> SessionCommandRequest {
        guard let subcommand = words.first, !helpWords.contains(subcommand), !asksForHelp(words) else { return .help }
        if versionWords.contains(subcommand) { return .version }
        var options = SessionCommandOptions(words: words.dropFirst())
        switch subcommand {
        case "sessions": return .listSessions(try listRequest(&options))
        case "read": return .readSession(try readRequest(&options))
        case "search": return .searchSessions(try searchRequest(&options))
        default: throw SessionCommandUsageError(message: "There is no command named “\(subcommand)”.")
        }
    }

    private static func asksForHelp(_ words: [String]) -> Bool {
        words.prefix { $0 != "--" }.contains { $0 == "--help" || $0 == "-h" }
    }

    private static func listRequest(_ options: inout SessionCommandOptions) throws -> SessionListRequest {
        var request = SessionListRequest()
        while let word = options.next() {
            switch word {
            case "--running": request.onlyRunning = true
            case "--limit": request.limit = try options.count(for: word)
            case "--json": request.printsJSON = true
            default:
                guard try options.read(word, into: &request.scope) else { throw unexpected(word) }
            }
        }
        return request
    }

    private static func readRequest(_ options: inout SessionCommandOptions) throws -> SessionReadRequest {
        var sessionIDs: [String] = []
        var scope = SessionCatalogScope()
        var lastCount: Int?
        var entryID: Int?
        var printsJSON = false
        while let word = options.next() {
            switch word {
            case "--last": lastCount = try options.count(for: word)
            case "--around": entryID = try options.messageNumber(for: word)
            case "--json": printsJSON = true
            default:
                if try options.read(word, into: &scope) { continue }
                guard !word.hasPrefix("-") else { throw unexpected(word) }
                sessionIDs.append(word)
            }
        }
        guard sessionIDs.count == 1 else { throw SessionCommandUsageError(message: "“read” takes one session ID.") }
        guard lastCount == nil || entryID == nil else {
            throw SessionCommandUsageError(message: "Use either --last or --around.")
        }
        var request = SessionReadRequest(sessionID: sessionIDs[0], scope: scope, printsJSON: printsJSON)
        if let lastCount { request.part = .last(lastCount) }
        if let entryID { request.part = .around(entryID: entryID) }
        return request
    }

    private static func searchRequest(_ options: inout SessionCommandOptions) throws -> SessionSearchRequest {
        var searchedWords: [String] = []
        var scope = SessionCatalogScope()
        var limit = SessionSearchRequest.standardLimit
        var printsJSON = false
        while let word = options.next() {
            switch word {
            case "--": searchedWords += options.remaining()
            case "--limit": limit = try options.count(for: word)
            case "--json": printsJSON = true
            default:
                if try options.read(word, into: &scope) { continue }
                guard !word.hasPrefix("--") else { throw unexpected(word) }
                searchedWords.append(word)
            }
        }
        guard let query = SessionMessageQuery(searchedWords.joined(separator: " ")) else {
            throw SessionCommandUsageError(message: "“search” takes the text to look for.")
        }
        return SessionSearchRequest(query: query, scope: scope, limit: limit, printsJSON: printsJSON)
    }

    private static func unexpected(_ word: String) -> SessionCommandUsageError {
        SessionCommandUsageError(message: "“\(word)” isn’t an option of this command.")
    }
}
