import Foundation
import Testing

@testable import JustSessions

@MainActor
struct UsageStatisticsServiceTests {
    private let temporary: TemporaryUsageLedger
    private let service: UsageStatisticsService
    private let readCount = LockedValue(0)

    init() throws {
        temporary = try TemporaryUsageLedger()
        service = UsageStatisticsService(
            ledger: temporary.ledger,
            reader: { [readCount] source, position in
                readCount.update { $0 += 1 }
                return try UsageSourceReader.read(source, from: position)
            }, publishInterval: .zero)
    }

    private func conversation(_ id: String, output: Int) throws -> Conversation {
        let file = temporary.folder.appendingPathComponent("\(id).jsonl")
        try Data(ClaudeUsageLine.reply(id, output: output).utf8).write(to: file)
        return .fixture(sessionID: id, sourceFile: file)
    }

    @Test func sessionsThatAppearWhileCountingAreCountedNext() async throws {
        defer { temporary.remove() }
        let user = UUID()
        service.beginUse(by: user)
        let first = try conversation("a", output: 1)
        service.update(with: [first])
        service.update(with: [first, try conversation("b", output: 2)])

        try await expectEventually { readCount.value == 2 }

        #expect(try await outputTokensOnceTheyReach(3) == 3)
        #expect(service.hasFinishedAnUpdate)
        #expect(service.failure == nil)
        service.endUse(by: user)
    }

    private func outputTokensOnceTheyReach(_ expected: Int64) async throws -> Int64? {
        let deadline = ContinuousClock.now + conditionTimeoutForASlowFullRun
        var counted: Int64?
        while counted != expected, ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(10))
            counted = await service.summary(of: .allTime, by: .tokens)?.total.tokens.output
        }
        return counted
    }

    @Test func nothingIsCountedInTheBackgroundUntilStatisticsWasOpened() async throws {
        defer { temporary.remove() }

        await service.updateInBackgroundIfDue(with: [try conversation("a", output: 1)])

        #expect(!temporary.ledger.isSaved)
        #expect(readCount.value == 0)
    }

    @Test func afterwardsSessionsAreCountedAboutOnceADay() async throws {
        defer { temporary.remove() }
        let conversation = try conversation("a", output: 1)
        try await temporary.ledger.updateCompleted(at: .now)

        await service.updateInBackgroundIfDue(with: [conversation], now: .now + 3_600)
        #expect(readCount.value == 0)

        await service.updateInBackgroundIfDue(with: [conversation], now: .now + 86_400)
        try await expectEventually { service.hasFinishedAnUpdate }
        #expect(readCount.value == 1)
    }

    @Test func aLedgerThatCannotBeOpenedIsReported() async throws {
        defer { temporary.remove() }
        try FileManager.default.createDirectory(at: temporary.file, withIntermediateDirectories: true)

        service.update(with: [try conversation("a", output: 1)])

        try await expectEventually { service.failure != nil }
        #expect(!service.hasFinishedAnUpdate)
    }
}
