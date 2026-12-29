import Foundation

@testable import JustSessions

struct TemporaryUsageLedger {
    let folder: URL
    let file: URL
    let ledger: UsageLedger

    init(timeZone: TimeZone = .gmt) throws {
        folder = try makeTemporaryDirectory()
        file = folder.appendingPathComponent("usage.sqlite")
        ledger = UsageLedger(file: file) { timeZone }
    }

    func remove() { try? FileManager.default.removeItem(at: folder) }

    func record(_ responses: [ResponseUsage], for session: String, parentID: String? = nil) async throws {
        let source = UsageSource.fixture(.claude, file: folder, sessionID: session, parentID: parentID)
        try await ledger.record([UsageReading(source: source, position: .startOver, responses: responses)])
    }

    /// Each session's sums, over all days, models and conditions.
    func sums() async throws -> [String: UsageSums] {
        let sessions = try await ledger.sessions()
        var sums: [String: UsageSums] = [:]
        for total in try await ledger.totals(since: nil) {
            sums[sessions[total.session]?.conversationID ?? "?", default: UsageSums()].add(total.sums)
        }
        return sums
    }
}

extension UsageSums {
    fileprivate mutating func add(_ other: UsageSums) {
        responseCount += other.responseCount
        tokens += other.tokens
        webSearchCount += other.webSearchCount
        recordedCostInUSD += other.recordedCostInUSD
        credits += other.credits
    }
}

extension ResponseUsage {
    static func fixture(
        _ id: String, at respondedAt: Int64 = 1_796_119_200, model: String = "claude-opus-5-6", input: Int64 = 0, output: Int64 = 0,
        conditions: UsagePricingConditions = UsagePricingConditions(promptSize: .upTo100K), cost: Double = 0, credits: Double = 0
    ) -> ResponseUsage {
        ResponseUsage(
            key: ResponseKey.key(id), respondedAt: respondedAt, modelID: model, conditions: conditions,
            tokens: TokenCounts(uncachedInput: input, output: output), recordedCostInUSD: cost, credits: credits)
    }
}
