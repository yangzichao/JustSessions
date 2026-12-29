import Foundation
import Testing

@testable import JustSessions

struct PiUsageReadingTests {
    @Test func repliesAndCompactionsAreCountedAtTheCostPiSaved() throws {
        let folder = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("session.jsonl")
        let usage = #"{"input":10,"output":20,"cacheRead":30,"cacheWrite":40,"cacheWrite1h":15,"cost":{"total":0.25}}"#
        let freeUsage = #"{"input":1,"output":2,"cacheRead":0,"cacheWrite":0,"cost":{"total":0}}"#
        try Data(
            """
            {"type":"session","id":"s1","timestamp":"2026-12-01T10:00:00.000Z"}
            {"type":"message","id":"a1","timestamp":"2026-12-01T10:00:01.000Z","message":{"role":"assistant","model":"claude-opus-5-6","usage":\(usage)}}
            {"type":"compaction","id":"a2","timestamp":"2026-12-01T10:00:02.000Z","usage":\(freeUsage)}

            """.utf8
        ).write(to: file)

        let responses = try UsageSource.fixture(.pi, file: file, provider: .pi).read().responses

        #expect(
            responses.map(\.tokens) == [
                TokenCounts(uncachedInput: 10, cacheRead: 30, cacheWrite: 25, longLivedCacheWrite: 15, output: 20),
                TokenCounts(uncachedInput: 1, output: 2),
            ])
        #expect(responses.map(\.recordedCostInUSD) == [0.25, 0])
        #expect(responses.map(\.conditions.costIsRecorded) == [true, false])
        #expect(responses.map(\.modelID) == ["claude-opus-5-6", "claude-opus-5-6"])
    }
}
