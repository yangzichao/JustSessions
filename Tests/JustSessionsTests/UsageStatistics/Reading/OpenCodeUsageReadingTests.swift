import Foundation
import Testing

@testable import JustSessions

struct OpenCodeUsageReadingTests {
    private static func usage(completed: Bool, cost: Double) -> [String: Any] {
        var time: [String: Any] = ["created": 1_796_000_000_000]
        if completed { time["completed"] = 1_796_000_005_000 }
        return [
            "role": "assistant", "modelID": "gpt-6.2-sol", "model": ["id": "gpt-6.2-sol", "providerID": "openai"], "time": time,
            "cost": cost, "tokens": ["input": 10, "output": 20, "reasoning": 5, "cache": ["read": 30, "write": 40]],
        ]
    }

    private static let countedTokens = TokenCounts(uncachedInput: 10, cacheRead: 30, cacheWrite: 40, output: 25)

    @Test func finishedRepliesOfAVersion1SessionAreCounted() throws {
        let folder = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let database = try OpenCodeDatabaseFixture(file: folder.appendingPathComponent("opencode.db"))
        try database.addSession("ses_1")
        try database.addUserPrompt("msg_1", session: "ses_1", createdAt: 1, text: "Fix")
        try database.addMessage("msg_2", session: "ses_1", createdAt: 2, data: Self.usage(completed: true, cost: 0.5))
        try database.addMessage("msg_3", session: "ses_1", createdAt: 3, data: Self.usage(completed: false, cost: 0))
        let source = UsageSource.fixture(.openCode, file: database.file, sessionID: "ses_1", provider: .opencode)

        let reading = try source.read()

        #expect(reading.responses.map(\.tokens) == [Self.countedTokens])
        #expect(reading.responses.first?.recordedCostInUSD == 0.5)
        #expect(reading.responses.first?.modelID == "gpt-6.2-sol")
        #expect(reading.position == .databaseRow(2))
    }

    @Test func aReplyThatFinishesLaterIsCountedThen() throws {
        let folder = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let database = try OpenCodeSessionV2DatabaseFixture(file: folder.appendingPathComponent("opencode.db"))
        try database.addSession("ses_1")
        try database.addMessage("msg_1", session: "ses_1", type: "assistant", seq: 4, data: Self.usage(completed: false, cost: 0))
        let source = UsageSource.fixture(.openCode, file: database.file, sessionID: "ses_1", provider: .opencode)
        let first = try source.read()
        #expect(first.responses.isEmpty)

        try database.rows.execute("DELETE FROM session_message")
        try database.addMessage("msg_1", session: "ses_1", type: "assistant", seq: 4, data: Self.usage(completed: true, cost: 0))
        let second = try source.read(from: first.position)

        #expect(second.responses.map(\.tokens) == [Self.countedTokens])
        #expect(second.responses.first?.conditions.costIsRecorded == false)
        #expect(second.position == .databaseRow(4))
    }
}
