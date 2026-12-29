import Foundation
import SQLite3
import Testing

@testable import JustSessions

struct UsageLedgerTests {
    @Test func aResponseReadAgainIsCountedOnce() async throws {
        let temporary = try TemporaryUsageLedger()
        defer { temporary.remove() }
        let responses = [ResponseUsage.fixture("a", output: 10), .fixture("b", output: 5)]

        try await temporary.record(responses, for: "session")
        try await temporary.record(responses, for: "session")

        let sums = try #require(try await temporary.sums()["session"])
        #expect(sums.responseCount == 2)
        #expect(sums.tokens.output == 15)
    }

    @Test func aResponseThatWasStillWrittenGrowsToItsFinalCounts() async throws {
        let temporary = try TemporaryUsageLedger()
        defer { temporary.remove() }
        try await temporary.record([.fixture("a", input: 90_000, output: 1)], for: "session")
        let grown = ResponseUsage.fixture("a", input: 120_000, output: 400, conditions: UsagePricingConditions(promptSize: .upTo200K))
        try await temporary.record([grown], for: "session")
        try await temporary.record([.fixture("a", input: 90_000, output: 1)], for: "session")

        let totals = try await temporary.ledger.totals(since: nil)

        #expect(totals.map(\.sums.tokens) == [grown.tokens])
        #expect(totals.map(\.conditions) == [grown.conditions])
    }

    @Test(arguments: [true, false])
    func aCopiedResponseBelongsToTheSessionItWasFirstWrittenIn(copyIsReadFirst: Bool) async throws {
        let temporary = try TemporaryUsageLedger()
        defer { temporary.remove() }
        let original = ResponseUsage.fixture("a", at: 1_000_000, output: 10)
        let copy = ResponseUsage.fixture("a", at: 2_000_000, output: 10)

        if copyIsReadFirst {
            try await temporary.record([copy], for: "fork")
            try await temporary.record([original], for: "session")
        } else {
            try await temporary.record([original], for: "session")
            try await temporary.record([copy], for: "fork")
        }

        #expect(try await temporary.sums().filter { $0.value.responseCount > 0 }.keys.sorted() == ["session"])
        #expect(try await temporary.ledger.totals(since: nil).map(\.day.number) == [1_000_000 / 86_400])
    }

    @Test func daysAreThoseOfTheTimeZoneUsageIsCountedIn() async throws {
        let temporary = try TemporaryUsageLedger(timeZone: TimeZone(secondsFromGMT: -8 * 3_600) ?? .gmt)
        defer { temporary.remove() }
        let midnightInGMT: Int64 = 20_000 * 86_400

        try await temporary.record(
            [.fixture("a", at: midnightInGMT + 7 * 3_600, output: 1), .fixture("b", at: midnightInGMT + 8 * 3_600, output: 2)],
            for: "session")

        let totals = try await temporary.ledger.totals(since: nil)
        #expect(Dictionary(uniqueKeysWithValues: totals.map { ($0.day.number, $0.sums.tokens.output) }) == [19_999: 1, 20_000: 2])
        #expect(try await temporary.ledger.totals(since: UsageDay(number: 20_000)).count == 1)
    }

    @Test func aLedgerOpenedAgainGoesOnWhereItWas() async throws {
        let temporary = try TemporaryUsageLedger()
        defer { temporary.remove() }
        let position = UsageReadPosition.log(
            UsageLogPosition(
                byteOffset: 7, precedingByteCount: 7, precedingChecksum: 9, codexContext: CodexUsageContext(modelID: "gpt-6-sol")))
        let source = UsageSource.fixture(.codex, file: temporary.folder, version: UsageSourceVersion(byteCount: 7, modifiedAt: 1.25))
        try await temporary.ledger.record([UsageReading(source: source, position: position, responses: [.fixture("a", output: 3)])])
        try await temporary.ledger.updateCompleted(at: Date(timeIntervalSince1970: 50))
        await temporary.ledger.close()

        let saved = try #require(try await temporary.ledger.savedSources()[source.key])

        #expect(saved.version == source.version)
        #expect(saved.position == position)
        #expect(try await temporary.ledger.lastCompletedUpdate() == Date(timeIntervalSince1970: 50))
        #expect(try await temporary.sums().values.map(\.tokens.output) == [3])
    }

    @Test func aDamagedLedgerIsKeptAsideAndCountingStartsAgain() async throws {
        let temporary = try TemporaryUsageLedger()
        defer { temporary.remove() }
        let damaged = Data(repeating: 0x55, count: 8_192)
        try damaged.write(to: temporary.file)

        try await temporary.record([.fixture("a", output: 3)], for: "session")

        #expect(try await temporary.sums().values.map(\.tokens.output) == [3])
        #expect(try Data(contentsOf: URL(fileURLWithPath: temporary.file.path + ".damaged")) == damaged)
    }

    @Test func aLedgerOfANewerVersionIsLeftAsItIs() async throws {
        let temporary = try TemporaryUsageLedger()
        defer { temporary.remove() }
        try await temporary.record([.fixture("a", output: 3)], for: "session")
        await temporary.ledger.close()
        var database: OpaquePointer?
        #expect(sqlite3_open(temporary.file.path, &database) == SQLITE_OK)
        #expect(sqlite3_exec(database, "PRAGMA user_version = 99", nil, nil, nil) == SQLITE_OK)
        sqlite3_close(database)

        await #expect(throws: UsageLedgerError.self) { try await temporary.ledger.savedSources() }

        #expect(!FileManager.default.fileExists(atPath: temporary.file.path + ".damaged"))
    }
}
