import Foundation
import Observation

/// Shared by every window. Counting runs while a window shows Statistics and, once the ledger exists, about once a day, so
/// sessions a CLI cleans up after a while were counted before.
@MainActor
@Observable
final class UsageStatisticsService {
    private(set) var progress: UsageUpdateProgress?
    private(set) var failure: String?
    private(set) var hasFinishedAnUpdate = false
    private(set) var ledgerRevision = 0

    @ObservationIgnored private let ledger: UsageLedger
    @ObservationIgnored private let updater: UsageLedgerUpdater
    @ObservationIgnored private let publishInterval: Duration
    @ObservationIgnored private let claudeCodePriceFile: ClaudeCodePriceFile?
    @ObservationIgnored private var users: Set<UUID> = []
    @ObservationIgnored private var updateTask: Task<Void, Never>?
    @ObservationIgnored private var queuedConversations: [Conversation]?
    @ObservationIgnored private var lastPublished: ContinuousClock.Instant?

    private static let backgroundUpdateInterval: TimeInterval = 20 * 60 * 60

    init(
        ledger: UsageLedger, reader: UsageLedgerUpdater.Reader? = nil, publishInterval: Duration = .milliseconds(400),
        claudeCodePriceFile: ClaudeCodePriceFile? = nil
    ) {
        self.ledger = ledger
        self.claudeCodePriceFile = claudeCodePriceFile
        self.publishInterval = publishInterval
        var updater = UsageLedgerUpdater(ledger: ledger)
        if let reader { updater.reader = reader }
        self.updater = updater
    }

    func beginUse(by user: UUID) { users.insert(user) }

    func endUse(by user: UUID) {
        guard users.remove(user) != nil, users.isEmpty else { return }
        queuedConversations = nil
        updateTask?.cancel()
        if updateTask == nil { closeLedger() }
    }

    func update(with conversations: [Conversation]) {
        guard updateTask == nil else {
            queuedConversations = conversations
            return
        }
        startUpdate(with: conversations, priority: .userInitiated)
    }

    func updateInBackgroundIfDue(with conversations: [Conversation], now: Date = .now) async {
        guard ledger.isSaved, users.isEmpty, updateTask == nil else { return }
        let lastUpdate = try? await ledger.lastCompletedUpdate()
        guard now.timeIntervalSince(lastUpdate ?? .distantPast) > Self.backgroundUpdateInterval else {
            closeLedgerWhenUnused()
            return
        }
        guard updateTask == nil else { return }
        startUpdate(with: conversations, priority: .utility)
    }

    func summary(of period: UsagePeriod, by measure: UsageMeasure, now: Date = .now, timeZone: TimeZone = .current) async -> UsageSummary? {
        let today = UsageDay(containing: now, in: timeZone)
        do {
            return try await Self.summary(of: period, by: measure, today: today, in: ledger, claudeCodePriceFile: claudeCodePriceFile)
        } catch {
            failure = error.localizedDescription
            return nil
        }
    }

    private nonisolated static func summary(
        of period: UsagePeriod, by measure: UsageMeasure, today: UsageDay, in ledger: UsageLedger, claudeCodePriceFile: ClaudeCodePriceFile?
    ) async throws -> UsageSummary {
        let totals = try await ledger.totals(since: period.firstDay(endingOn: today))
        let bundledPrices = ModelPriceList.bundled
        let builder = UsageSummaryBuilder(
            sessions: try await ledger.sessions(), period: period, measure: measure, today: today,
            prices: claudeCodePriceFile?.priceList().map(bundledPrices.merged) ?? bundledPrices)
        return builder.summary(of: totals)
    }

    private func startUpdate(with conversations: [Conversation], priority: TaskPriority) {
        let updater = updater
        updateTask = Task(priority: priority) { [weak self] in
            do {
                try await updater.update(with: conversations) { [weak self] in await self?.publish($0) }
                self?.failure = nil
                self?.hasFinishedAnUpdate = true
            } catch is CancellationError {
            } catch {
                self?.failure = error.localizedDescription
            }
            self?.updateFinished()
        }
    }

    private func publish(_ progress: UsageUpdateProgress) {
        let now = ContinuousClock.now
        if let lastPublished, now - lastPublished < publishInterval { return }
        lastPublished = now
        self.progress = progress
        if progress.readCount > 0 { ledgerRevision += 1 }
    }

    private func updateFinished() {
        updateTask = nil
        lastPublished = nil
        progress = nil
        ledgerRevision += 1
        if let queuedConversations {
            self.queuedConversations = nil
            startUpdate(with: queuedConversations, priority: .userInitiated)
        } else {
            closeLedgerWhenUnused()
        }
    }

    private func closeLedgerWhenUnused() {
        if users.isEmpty, updateTask == nil { closeLedger() }
    }

    private func closeLedger() {
        Task { [ledger] in await ledger.close() }
    }
}
