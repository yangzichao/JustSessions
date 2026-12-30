import Testing

@testable import JustSessions

struct SessionCommandParserTests {
    private func request(_ words: String...) throws -> SessionCommandRequest { try SessionCommandParser.request(from: words) }

    private func message(of words: [String]) -> String? {
        do {
            _ = try SessionCommandParser.request(from: words)
            return nil
        } catch {
            return (error as? SessionCommandUsageError)?.message
        }
    }

    @Test func withoutWordsOrWithHelpAnywhereItShowsTheHelp() throws {
        #expect(try SessionCommandParser.request(from: []) == .help)
        #expect(try request("help") == .help)
        #expect(try request("sessions", "--help") == .help)
        #expect(try request("read", "-h") == .help)
        #expect(try request("--version") == .version)
    }

    @Test func sessionsTakesItsOptionsInAnyOrder() throws {
        #expect(try request("sessions") == .listSessions(SessionListRequest()))
        let expected = SessionListRequest(
            scope: SessionCatalogScope(projects: .named("../app"), provider: .codex, includesArchived: true), onlyRunning: true, limit: 5,
            printsJSON: true)
        #expect(
            try request("sessions", "--json", "--limit", "5", "--project", "../app", "--running", "--cli", "codex", "--archived")
                == .listSessions(expected))
    }

    @Test(arguments: [("claude", ConversationProvider.claude), ("Claude Code", .claude), ("agy", .antigravity), ("kiro", .kiro)])
    func aCLIGoesByItsShortNameItsCommandOrItsFullName(name: String, provider: ConversationProvider) throws {
        #expect(try request("sessions", "--cli", name) == .listSessions(SessionListRequest(scope: SessionCatalogScope(provider: provider))))
    }

    @Test func searchJoinsItsWordsAndTakesAnyTextAfterTwoDashes() throws {
        let query = try #require(SessionMessageQuery("login timeout"))
        #expect(
            try request("search", "login", "timeout", "--all-projects")
                == .searchSessions(SessionSearchRequest(query: query, scope: SessionCatalogScope(projects: .all))))
        for text in ["--json", "--help"] {
            let query = try #require(SessionMessageQuery(text))
            #expect(try request("search", "--", text) == .searchSessions(SessionSearchRequest(query: query)))
        }
    }

    @Test func readTakesTheLastMessagesOrThoseAroundOne() throws {
        #expect(try request("read", "abc") == .readSession(SessionReadRequest(sessionID: "abc")))
        #expect(try request("read", "abc", "--last", "3") == .readSession(SessionReadRequest(sessionID: "abc", part: .last(3))))
        #expect(
            try request("read", "--around", "-1048576", "abc")
                == .readSession(SessionReadRequest(sessionID: "abc", part: .around(entryID: -1_048_576))))
    }

    @Test(
        arguments: [
            ["bogus"], ["sessions", "extra"], ["sessions", "--limit"], ["sessions", "--limit", "0"], ["sessions", "--limit", "many"],
            ["sessions", "--cli", "vim"], ["sessions", "--project", "/a", "--all-projects"], ["search"], ["search", "  "],
            ["search", "a", "--running"], ["read"], ["read", "a", "b"], ["read", "a", "--last", "2", "--around", "4"],
            ["read", "a", "--around", "x"],
        ])
    func aWrongCommandSaysWhatIsWrong(words: [String]) {
        #expect(message(of: words)?.isEmpty == false)
    }
}
