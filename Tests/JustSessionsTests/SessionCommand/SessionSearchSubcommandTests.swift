import Foundation
import Testing

@testable import JustSessions

struct SessionSearchSubcommandTests {
    private func search(_ text: String, in fixture: SessionCommandFixture, running: RunningAppSessions = .none) async throws
        -> SessionCommandResult
    {
        let query = try #require(SessionMessageQuery(text))
        return try await SessionSearchSubcommand(catalog: fixture.catalog(running: running), cache: fixture.messageCache())
            .result(of: SessionSearchRequest(query: query))
    }

    @Test func aSessionIsFoundByWhatWasSaidInIt() async throws {
        let fixture = try SessionCommandFixture()
        defer { fixture.remove() }
        let found = try fixture.addSession(in: fixture.appProject, prompts: ["Start", "The café login times out"])
        try fixture.addSession(in: fixture.appProject, prompts: ["Something else"])
        try fixture.addSession(in: fixture.otherProject, prompts: ["The cafe login elsewhere"])

        let result = try await search("CAFE LOGIN", in: fixture)

        let output = try #require(result.output)
        #expect(output.contains(found))
        #expect(output.contains("message \(TranscriptPageIdentity.entryID(record: 2, part: 0)): The café login times out"))
        #expect(!output.contains("elsewhere"))
        #expect(result.notes == ["Found “CAFE LOGIN” in 1 session in \(fixture.appProject.path)."])
    }

    @Test func theSessionThatAsksIsLeftOut() async throws {
        let fixture = try SessionCommandFixture()
        defer { fixture.remove() }
        let asking = try fixture.addSession(in: fixture.appProject, prompts: ["Find the flux capacitor"])
        let running = RunningAppSessions(
            tmuxSessionNames: ["justsessions-claude-\(asking)"], currentTmuxSessionName: "justsessions-claude-\(asking)")

        let result = try await search("flux capacitor", in: fixture, running: running)

        #expect(result == SessionCommandResult(notes: ["No session in \(fixture.appProject.path) holds “flux capacitor”."]))
    }

    @Test func aTitleIsEnough() async throws {
        let fixture = try SessionCommandFixture()
        defer { fixture.remove() }
        let sessionID = try fixture.addSession(in: fixture.appProject, prompts: ["Start"])
        var catalog = fixture.catalog()
        catalog.customizations.titles = ConversationTitleAliases(customTitlesByConversationID: ["Claude Code:\(sessionID)": "Release plan"])

        let query = try #require(SessionMessageQuery("release"))

        let result = try await SessionSearchSubcommand(catalog: catalog, cache: fixture.messageCache())
            .result(of: SessionSearchRequest(query: query))
        let output = try #require(result.output)

        #expect(output.contains("Release plan"))
        #expect(!output.contains("message "))
    }
}
