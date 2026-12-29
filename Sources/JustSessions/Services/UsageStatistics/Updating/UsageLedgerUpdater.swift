import Foundation

/// Reads what was added to the sources that changed, several at once, and records it in their order.
struct UsageLedgerUpdater: Sendable {
    typealias Reader = @Sendable (UsageSource, UsageReadPosition?) throws -> UsageReading

    private static let concurrentReadCount = max(3, ProcessInfo.processInfo.activeProcessorCount / 2)
    private static let largestBatchResponseCount = 4_000
    private static let longestBatchDuration: Duration = .milliseconds(200)

    let ledger: UsageLedger
    var reader: Reader = { try UsageSourceReader.read($0, from: $1) }

    func update(
        with conversations: [Conversation], onProgress: @Sendable (UsageUpdateProgress) async -> Void
    ) async throws {
        let sources = UsageSourceFinder.sources(of: conversations)
        let saved = try await ledger.savedSources()
        try Task.checkCancellation()
        let changedSources = sources.filter { saved[$0.key]?.version != $0.version }
        if !changedSources.isEmpty { try await read(changedSources, savedSources: saved, onProgress: onProgress) }
        try await ledger.updateCompleted(at: .now)
    }

    private func read(
        _ sources: [UsageSource], savedSources: [String: SavedUsageSource],
        onProgress: @Sendable (UsageUpdateProgress) async -> Void
    ) async throws {
        let reader = reader
        try await withThrowingTaskGroup(of: (Int, UsageReading?).self) { group in
            var unread = sources.enumerated().makeIterator()
            func readNext() {
                guard let (index, source) = unread.next() else { return }
                let saved = savedSources[source.key]
                group.addTask {
                    do {
                        return (index, try reader(source, saved?.position))
                    } catch is CancellationError {
                        throw CancellationError()
                    } catch {
                        return (index, nil)
                    }
                }
            }
            for _ in 0..<Self.concurrentReadCount { readNext() }

            await onProgress(UsageUpdateProgress(readCount: 0, totalCount: sources.count))
            var queue = ReadingQueue()
            var batch: [UsageReading] = []
            var batchResponseCount = 0
            var lastRecorded = ContinuousClock.now
            while let (index, reading) = try await group.next() {
                readNext()
                for reading in queue.add(reading, at: index) {
                    batch.append(reading)
                    batchResponseCount += reading.responses.count
                }
                let isLast = queue.releasedCount == sources.count
                guard
                    isLast || batchResponseCount >= Self.largestBatchResponseCount
                        || ContinuousClock.now - lastRecorded >= Self.longestBatchDuration
                else { continue }
                try await ledger.record(batch)
                batch = []
                batchResponseCount = 0
                lastRecorded = .now
                await onProgress(UsageUpdateProgress(readCount: queue.releasedCount, totalCount: sources.count))
            }
        }
    }
}

/// Releases readings in the order of their sources. An unreadable source is passed over and read again next time.
private struct ReadingQueue {
    private var waiting: [Int: UsageReading?] = [:]
    private(set) var releasedCount = 0

    mutating func add(_ reading: UsageReading?, at index: Int) -> [UsageReading] {
        waiting[index] = .some(reading)
        var released: [UsageReading] = []
        while let next = waiting.removeValue(forKey: releasedCount) {
            if let next { released.append(next) }
            releasedCount += 1
        }
        return released
    }
}
