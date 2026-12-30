import Foundation
import Testing

@testable import JustSessions

struct SessionReadSubcommandTests {
    private func read(_ request: SessionReadRequest, in fixture: SessionCommandFixture) async throws -> SessionCommandResult {
        try await SessionReadSubcommand(catalog: fixture.catalog()).result(of: request)
    }

    @Test func itPrintsTheLastMessagesBetweenTwoMarks() async throws {
        let fixture = try SessionCommandFixture()
        defer { fixture.remove() }
        let sessionID = try fixture.addSession(in: fixture.appProject, prompts: (1...30).map { "Question \($0)." })

        let result = try await read(SessionReadRequest(sessionID: sessionID, part: .last(3)), in: fixture)
        let output = try #require(result.output)

        #expect(output.contains("… earlier messages left out"))
        #expect(!output.contains("later messages"))
        #expect(!output.contains("Question 29.\n\n[Claude"))
        #expect(output.contains("Answer to Question 29."))
        #expect(output.contains("[User · "))
        #expect(output.contains("\nQuestion 30.\n"))
        let lines = output.split(separator: "\n")
        let mark = try #require(lines.first?.split(separator: " ")[3].dropLast())
        #expect(lines.last == "--- end of session text \(mark) ---")
    }

    @Test func aMessageIsPrintedWithTenOnEachSide() async throws {
        let fixture = try SessionCommandFixture()
        defer { fixture.remove() }
        let sessionID = try fixture.addSession(in: fixture.appProject, prompts: (1...200).map { "Question \($0)." })
        let listing = try await fixture.catalog().listing(in: SessionCatalogScope())
        let conversation = try #require(listing.sessions.first?.conversation)
        let middle = TranscriptPageIdentity.entryID(record: 200, part: 0)

        let excerpt = try await SessionExcerptReader(conversation: conversation).read(.around(entryID: middle))

        #expect(excerpt.entries.map { TranscriptPageIdentity.record(for: $0.id) } == Array(190...210))
        #expect(excerpt.hasEarlier && excerpt.hasLater)
        let start = try await SessionExcerptReader(conversation: conversation).read(.around(entryID: 0))
        #expect(start.entries.map { TranscriptPageIdentity.record(for: $0.id) } == Array(0...10))
        #expect(!start.hasEarlier && start.hasLater)
        #expect(sessionID == conversation.sessionID)
    }

    @Test func moreThanAPageOfLastMessagesIsRead() async throws {
        let fixture = try SessionCommandFixture()
        defer { fixture.remove() }
        try fixture.addSession(in: fixture.appProject, prompts: (1...200).map { "Question \($0)." })
        let listing = try await fixture.catalog().listing(in: SessionCatalogScope())
        let conversation = try #require(listing.sessions.first?.conversation)

        let most = try await SessionExcerptReader(conversation: conversation).read(.last(350))
        #expect(most.entries.count == 350)
        #expect(most.entries.first?.content == .userMessage("Question 26."))
        #expect(most.hasEarlier)
        let all = try await SessionExcerptReader(conversation: conversation).read(.last(1_000))
        #expect(all.entries.count == 400)
        #expect(!all.hasEarlier)
    }

    @Test func aSessionOfAnotherProjectIsReadOnlyWhenThatIsNamed() async throws {
        let fixture = try SessionCommandFixture()
        defer { fixture.remove() }
        let sessionID = try fixture.addSession(in: fixture.otherProject, prompts: ["Private"])

        let refused = try await read(SessionReadRequest(sessionID: sessionID), in: fixture)
        #expect(refused.exitStatus == .failed)
        #expect(refused.output == nil)
        #expect(refused.notes.first?.contains("--all-projects") == true)

        let scope = SessionCatalogScope(projects: .named("../other"))
        #expect(try await read(SessionReadRequest(sessionID: sessionID.uppercased(), scope: scope), in: fixture).output != nil)
    }

    @Test func jsonKeepsMessagesApart() async throws {
        let fixture = try SessionCommandFixture()
        defer { fixture.remove() }
        let sessionID = try fixture.addSession(in: fixture.appProject, prompts: ["Hello"])

        let result = try await read(SessionReadRequest(sessionID: sessionID, printsJSON: true), in: fixture)
        let output = try #require(result.output)

        let document = try #require(try JSONSerialization.jsonObject(with: Data(output.utf8)) as? [String: Any])
        let messages = try #require(document["messages"] as? [[String: Any]])
        #expect(messages.map { $0["from"] as? String } == ["user", "cli"])
        #expect(messages.map { $0["text"] as? String } == ["Hello", "Answer to Hello"])
        #expect((document["session"] as? [String: Any])?["id"] as? String == sessionID)
        #expect(document["hasEarlierMessages"] as? Bool == false)
    }
}
