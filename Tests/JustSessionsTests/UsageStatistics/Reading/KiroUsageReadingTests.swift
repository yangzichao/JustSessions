import Foundation
import Testing

@testable import JustSessions

struct KiroUsageReadingTests {
    @Test func creditsOfEachTurnAreCounted() throws {
        let folder = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let summary: [String: Any] = [
            "type": "usage_summary",
            "promptTurnSummaries": [
                ["unit": "credit", "usage": 1.5], ["unit": "credit", "usage": 0.25], ["unit": "minute", "usage": 9],
            ],
        ]
        let session = try KiroV3SessionFixture(sessionsRoot: folder).writeSession(
            projectPath: "/tmp/project", events: [KiroV3SessionFixture.user("Fix"), summary])

        let responses = try UsageSource.fixture(.kiroV3, file: session.messagesFile, provider: .kiro).read().responses

        #expect(responses.map(\.credits) == [1.75])
    }

    @Test func creditsInAClassicSessionsStateAreCounted() throws {
        let folder = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("session.json")
        try Data(
            """
            {"session_state":{"rts_model_state":{"model_info":{"model_id":"claude-sonnet-5.5"}},"conversation_metadata":{
            "user_turn_metadatas":[{"end_timestamp":"2026-12-01T10:00:00Z","metering_usage":[{"value":0.5,"unit":"credit"},
            {"value":0.75,"unit":"credit"}]},{"end_timestamp":"2026-12-01T10:05:00Z","metering_usage":[]}]}}}
            """.utf8
        ).write(to: file)

        let reading = try UsageSource.fixture(.kiroClassic, file: file, provider: .kiro).read()

        #expect(reading.responses.map(\.credits) == [1.25])
        #expect(reading.responses.first?.modelID == "claude-sonnet-5.5")
        #expect(reading.position == .startOver)
    }
}
