struct SessionCommandOptions {
    private var words: ArraySlice<String>

    init(words: ArraySlice<String>) {
        self.words = words
    }

    mutating func next() -> String? { words.popFirst() }

    mutating func remaining() -> [String] {
        defer { words = [] }
        return Array(words)
    }

    mutating func read(_ word: String, into scope: inout SessionCatalogScope) throws -> Bool {
        switch word {
        case "--project":
            guard scope.projects != .all else { throw Self.twoProjectChoices }
            scope.projects = .named(try value(for: word))
        case "--all-projects":
            guard scope.projects == .current else { throw Self.twoProjectChoices }
            scope.projects = .all
        case "--cli":
            scope.provider = try provider(named: value(for: word))
        case "--archived":
            scope.includesArchived = true
        default:
            return false
        }
        return true
    }

    mutating func count(for option: String) throws -> Int {
        guard let count = Int(try value(for: option)), count > 0 else {
            throw SessionCommandUsageError(message: "“\(option)” takes a number above 0.")
        }
        return count
    }

    mutating func messageNumber(for option: String) throws -> Int {
        guard let number = Int(try value(for: option)) else {
            throw SessionCommandUsageError(message: "“\(option)” takes a message number, as search and read print it.")
        }
        return number
    }

    private mutating func value(for option: String) throws -> String {
        guard let value = words.popFirst() else { throw SessionCommandUsageError(message: "“\(option)” needs a value.") }
        return value
    }

    private func provider(named name: String) throws -> ConversationProvider {
        let name = name.lowercased()
        guard
            let provider = ConversationProvider.allCases.first(where: {
                [$0.commandLineName, $0.executableName, $0.rawValue.lowercased()].contains(name)
            })
        else {
            let names = ConversationProvider.allCases.map(\.commandLineName).joined(separator: ", ")
            throw SessionCommandUsageError(message: "“\(name)” isn’t a CLI JustSessions knows. Use one of: \(names).")
        }
        return provider
    }

    private static let twoProjectChoices = SessionCommandUsageError(message: "Use either --project or --all-projects.")
}

extension ConversationProvider {
    var commandLineName: String {
        switch self {
        case .claude: "claude"
        case .codex: "codex"
        case .antigravity: "antigravity"
        case .kiro: "kiro"
        case .opencode: "opencode"
        case .pi: "pi"
        }
    }
}
