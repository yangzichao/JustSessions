import Foundation
import Testing

@testable import JustSessions

struct AntigravityUsageReadingTests {
    @Test func eachModelCallCountsAndTheNewestRowIsReadAgain() throws {
        let folder = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let session = try AntigravitySessionFixture(configurationDirectory: folder)
        try AntigravitySessionFixture.execute(["CREATE TABLE gen_metadata (idx INTEGER PRIMARY KEY, data BLOB)"], at: session.databaseFile)
        let source = UsageSource.fixture(.antigravity, file: session.databaseFile, provider: .antigravity)
        try session.saveGeneration(index: 0, input: 100, output: 20, cacheRead: 900)
        try session.saveGeneration(index: 1, input: 50, output: 1, cacheRead: 1_000)

        let first = try source.read()
        try session.saveGeneration(index: 1, input: 50, output: 30, cacheRead: 1_000)
        try session.saveGeneration(index: 2, input: 7, output: 8, cacheRead: 0)
        let second = try source.read(from: first.position)

        #expect(first.position == .databaseRow(1))
        #expect(first.responses.map(\.tokens.output) == [20, 1])
        #expect(first.responses[0].tokens == TokenCounts(uncachedInput: 100, cacheRead: 900, output: 20))
        #expect(first.responses[0].modelID == "Gemini 4 Pro")
        #expect(first.responses[0].respondedAt == 1_796_119_200)
        #expect(second.position == .databaseRow(2))
        #expect(second.responses.map(\.tokens.output) == [30, 8])
        #expect(second.responses[0].key == first.responses[1].key)
    }

    @Test func aDatabaseOfAnOlderVersionHasNothingToCount() throws {
        let folder = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let session = try AntigravitySessionFixture(configurationDirectory: folder)

        let reading = try UsageSource.fixture(.antigravity, file: session.databaseFile, provider: .antigravity).read()

        #expect(reading.responses.isEmpty)
    }
}

extension AntigravitySessionFixture {
    fileprivate func saveGeneration(index: Int, input: Int, output: Int, cacheRead: Int) throws {
        let usage = Self.integer(2, input) + Self.integer(3, output) + Self.integer(5, cacheRead)
        let respondedAt = Self.field(4, Self.integer(1, 1_796_119_200))
        let generation = Self.field(1, Self.field(4, usage) + Self.field(9, respondedAt) + Self.field(21, Data("Gemini 4 Pro".utf8)))
        let hex = generation.map { String(format: "%02x", $0) }.joined()
        try Self.execute(["INSERT OR REPLACE INTO gen_metadata VALUES (\(index), x'\(hex)')"], at: databaseFile)
    }
}
