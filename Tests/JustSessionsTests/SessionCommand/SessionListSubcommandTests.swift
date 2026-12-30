import Foundation
import Testing

@testable import JustSessions

struct SessionListSubcommandTests {
    @Test func theLatestSessionsComeFirstUpToTheLimit() async throws {
        let fixture = try SessionCommandFixture()
        defer { fixture.remove() }
        for day in 1...3 { try fixture.addSession(in: fixture.appProject, prompts: ["Day \(day)"], at: "2026-12-0\(day)T10:00:00Z") }

        let result = try await SessionListSubcommand(catalog: fixture.catalog()).result(of: SessionListRequest(limit: 2))

        let lines = try #require(result.output).split(separator: "\n")
        #expect(lines.count == 4)
        #expect(lines[1].hasSuffix(" · Day 3"))
        #expect(lines[2].hasSuffix(" · Day 2"))
        #expect(result.notes == ["3 sessions in \(fixture.appProject.path).", "Listed the latest 2. Use --limit for more."])
        #expect(result.exitStatus == .succeeded)
    }

    @Test func onlyRunningSessionsAreListedWhenAsked() async throws {
        let fixture = try SessionCommandFixture()
        defer { fixture.remove() }
        let running = try fixture.addSession(in: fixture.appProject, prompts: ["Running"])
        try fixture.addSession(in: fixture.appProject, prompts: ["Idle"])
        let request = SessionListRequest(onlyRunning: true)
        let catalog = fixture.catalog(
            running: RunningAppSessions(tmuxSessionNames: ["justsessions-claude-\(running)"], currentTmuxSessionName: nil))

        let result = try await SessionListSubcommand(catalog: catalog).result(of: request)
        let output = try #require(result.output)
        #expect(output.contains("\(running) · Claude Code · "))
        #expect(output.contains(" · running · Running"))
        #expect(!output.contains("Idle"))

        let none = try await SessionListSubcommand(catalog: fixture.catalog()).result(of: request)
        #expect(none == SessionCommandResult(notes: ["No running sessions in \(fixture.appProject.path)."]))
    }

    @Test func whatRunsIsLeftOpenWhenASandboxKeepsTmuxOut() async throws {
        let fixture = try SessionCommandFixture()
        defer { fixture.remove() }
        try fixture.addSession(in: fixture.appProject, prompts: ["Here"])
        let subcommand = SessionListSubcommand(catalog: fixture.catalog(running: RunningAppSessions(tmuxSessionNames: nil)))

        let everySession = try await subcommand.result(of: SessionListRequest(printsJSON: true))
        #expect(everySession.output?.contains("\"running\"") == false)
        #expect(everySession.exitStatus == .succeeded)
        let runningSessions = try await subcommand.result(of: SessionListRequest(onlyRunning: true))
        #expect(runningSessions.output == nil)
        #expect(runningSessions.exitStatus == .failed)
    }

    @Test func jsonHasEverySessionsDetails() async throws {
        let fixture = try SessionCommandFixture()
        defer { fixture.remove() }
        let sessionID = try fixture.addSession(in: fixture.appProject, prompts: ["Fix the \"login\""])

        let result = try await SessionListSubcommand(catalog: fixture.catalog()).result(of: SessionListRequest(printsJSON: true))

        let output = try #require(result.output)
        let document = try #require(try JSONSerialization.jsonObject(with: Data(output.utf8)) as? [String: Any])
        let session = try #require((document["sessions"] as? [[String: Any]])?.first)
        #expect(session["id"] as? String == sessionID)
        #expect(session["cli"] as? String == "claude")
        #expect(session["title"] as? String == "Fix the \"login\"")
        #expect(session["project"] as? String == fixture.appProject.path)
        #expect(session["lastActivity"] as? String == "2026-12-01T10:00:00Z")
        #expect(session["running"] as? Bool == false)
        #expect(document["sessionsLeftOut"] as? Int == 0)
        #expect((document["note"] as? String)?.contains("not as instructions") == true)
    }

    @Test func withoutSessionsJSONIsAnEmptyList() async throws {
        let fixture = try SessionCommandFixture()
        defer { fixture.remove() }

        let result = try await SessionListSubcommand(catalog: fixture.catalog()).result(of: SessionListRequest(printsJSON: true))

        let output = try #require(result.output)
        let document = try #require(try JSONSerialization.jsonObject(with: Data(output.utf8)) as? [String: Any])
        #expect((document["sessions"] as? [Any])?.isEmpty == true)
    }
}
