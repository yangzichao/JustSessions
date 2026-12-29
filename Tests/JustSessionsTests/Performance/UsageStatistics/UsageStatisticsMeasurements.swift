import Foundation
import Testing

@testable import JustSessions

@Suite(.serialized)
struct UsageStatisticsMeasurements {
    private static let sessionCount = 100
    private static let replyCountInASession = 400
    private static let toolOutputByteCount = 9_000
    private static let manySessionCount: Int64 = 20_000
    private static let manyResponseCount: Int64 = 1_000_000

    @Test func countingSessions() async throws {
        guard SidebarInteractionMeasurements.isEnabled else { return }
        let temporary = try TemporaryUsageLedger()
        defer { temporary.remove() }
        let conversations = try Self.writeSessions(in: temporary.folder)
        let byteCount = conversations.reduce(0) { $0 + (FileStatus(of: $1.sourceFile)?.byteCount ?? 0) }
        let scenario = "\(Self.sessionCount) Claude Code sessions, \(byteCount >> 20) MiB"
        let updater = UsageLedgerUpdater(ledger: temporary.ledger)
        func measure(_ metric: String, runs: Int, _ prepare: (Int) throws -> Void = { _ in }) async throws {
            var durations: [Duration] = []
            for run in 0..<runs {
                try prepare(run)
                let start = ContinuousClock.now
                try await updater.update(with: conversations) { _ in }
                durations.append(ContinuousClock.now - start)
            }
            perfReport(scenario, metric, durations.sorted()[runs / 2])
        }

        try await measure("first count", runs: 1)
        try await measure("counting again, nothing changed", runs: 9)
        try await measure("counting again, one reply added", runs: 9) { run in
            try conversations[run].sourceFile.append(ClaudeUsageLine.reply("added-\(run)", output: 10))
        }
        let responseCount = try await temporary.sums().values.reduce(0) { $0 + $1.responseCount }
        #expect(responseCount == Int64(Self.sessionCount * Self.replyCountInASession + 9))
    }

    @Test func aLedgerOfManyYears() async throws {
        guard SidebarInteractionMeasurements.isEnabled else { return }
        let temporary = try TemporaryUsageLedger()
        defer { temporary.remove() }
        let scenario = "\(Self.manyResponseCount) counted responses in \(Self.manySessionCount) sessions over 10 years"
        try await Self.record(Self.manyResponseCount, in: temporary)
        let byteCount = (FileStatus(of: temporary.file)?.byteCount ?? 0) >> 20
        perfReport(scenario, "ledger", "\(byteCount) MiB")
        await temporary.ledger.close()

        for run in ["opened", "again"] {
            for period in UsagePeriod.allCases {
                let start = ContinuousClock.now
                let today = UsageDay(number: 20_000)
                let totals = try await temporary.ledger.totals(since: period.firstDay(endingOn: today))
                let sessions = try await temporary.ledger.sessions()
                _ = UsageSummaryBuilder(sessions: sessions, period: period, measure: .cost, today: today).summary(of: totals)
                perfReport(scenario, "summary of \(period), \(run)", ContinuousClock.now - start)
            }
            var start = ContinuousClock.now
            #expect(try await temporary.ledger.savedSources().count == Int(Self.manySessionCount))
            perfReport(scenario, "finding what changed, \(run)", ContinuousClock.now - start)
            start = .now
            try await temporary.record([.fixture("added \(run)", output: 5)], for: "0")
            perfReport(scenario, "recording one more response, \(run)", ContinuousClock.now - start)
        }
    }

    private static func writeSessions(in folder: URL) throws -> [Conversation] {
        let toolOutput = ClaudeUsageLine.prompt(String(repeating: "let value = compute(input)", count: toolOutputByteCount / 26))
        return try (0..<sessionCount).map { session in
            var lines = ""
            for reply in 0..<replyCountInASession {
                lines += toolOutput
                for output in [1, 200] {
                    lines += ClaudeUsageLine.reply("\(session)-\(reply)", input: 5, cacheRead: 80_000, cacheWrite: 900, output: output)
                }
            }
            let file = folder.appendingPathComponent("\(session).jsonl")
            try Data(lines.utf8).write(to: file)
            return .fixture(sessionID: "\(session)", sourceFile: file)
        }
    }

    private static func record(_ responseCount: Int64, in temporary: TemporaryUsageLedger) async throws {
        let responsesInASession = responseCount / manySessionCount
        let secondsInTenYears: Int64 = 10 * 365 * 86_400
        let models = ["claude-opus-5-6", "claude-sonnet-5-6", "gpt-6.2-sol"]
        var readings: [UsageReading] = []
        for session in 0..<manySessionCount {
            let startedAt = 20_000 * 86_400 - secondsInTenYears + session * secondsInTenYears / manySessionCount
            let responses = (0..<responsesInASession).map { response in
                ResponseUsage.fixture(
                    "\(session)-\(response)", at: startedAt + response * 1_800, model: models[Int(response % 3)], input: 500, output: 90)
            }
            let source = UsageSource.fixture(
                .claude, file: temporary.folder, sessionID: "\(session)", projectPath: "/tmp/project-\(session % 200)")
            readings.append(UsageReading(source: source, position: .startOver, responses: responses))
            if readings.count == 200 {
                try await temporary.ledger.record(readings)
                readings = []
            }
        }
        try await temporary.ledger.record(readings)
    }
}
