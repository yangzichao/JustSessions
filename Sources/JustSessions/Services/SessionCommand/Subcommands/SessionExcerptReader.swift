import Foundation

struct SessionExcerpt: Sendable, Equatable {
    let entries: [TranscriptEntry]
    let hasEarlier: Bool
    let hasLater: Bool
}

struct SessionExcerptReader {
    static let entryCountOnEachSideOfAMessage = 10

    let conversation: Conversation
    var limits = TranscriptPageLimits()

    func read(_ part: SessionReadRequest.Part) async throws -> SessionExcerpt {
        let source = TranscriptPageSource(
            file: conversation.sourceFile, provider: conversation.provider, sessionID: conversation.sessionID, limits: limits,
            decodesImages: false)
        switch part {
        case .last(let count):
            let end = try await source.read(.latest, preparesMarkdown: false)
            let earlier = try await entries(before: end, count: count - end.entries.count, from: source)
            let entries = earlier.entries + end.entries
            return SessionExcerpt(entries: entries.suffix(count), hasEarlier: earlier.hasMore || entries.count > count, hasLater: false)
        case .around(let entryID):
            return try await excerpt(around: entryID, from: source)
        }
    }

    private func excerpt(around entryID: Int, from source: TranscriptPageSource) async throws -> SessionExcerpt {
        let sideCount = Self.entryCountOnEachSideOfAMessage
        let page = try await source.read(.around(entryID), preparesMarkdown: false)
        let earlier = try await entries(before: page, count: sideCount, from: source)
        let later = try await entries(after: page, count: sideCount + 1, from: source)
        let entries = earlier.entries + page.entries + later.entries
        guard let position = entries.lastIndex(where: { $0.id <= entryID }) else { throw SessionExcerptError.noSuchMessage(entryID) }
        let first = max(0, position - sideCount)
        let end = min(entries.count, position + sideCount + 1)
        return SessionExcerpt(
            entries: Array(entries[first..<end]), hasEarlier: earlier.hasMore || first > 0, hasLater: later.hasMore || end < entries.count)
    }

    private func entries(
        before page: TranscriptPage, count: Int, from source: TranscriptPageSource
    ) async throws -> (entries: [TranscriptEntry], hasMore: Bool) {
        var entries: [TranscriptEntry] = []
        var earliestPage = page
        while entries.count < count, earliestPage.hasEarlier {
            earliestPage = try await source.read(.before(earliestPage.records.lowerBound), preparesMarkdown: false)
            entries = earliestPage.entries + entries
        }
        return (entries, earliestPage.hasEarlier)
    }

    private func entries(
        after page: TranscriptPage, count: Int, from source: TranscriptPageSource
    ) async throws -> (entries: [TranscriptEntry], hasMore: Bool) {
        var entries: [TranscriptEntry] = []
        var latestPage = page
        while page.entries.count + entries.count < count, latestPage.hasLater {
            latestPage = try await source.read(.after(latestPage.records.upperBound), preparesMarkdown: false)
            entries += latestPage.entries
        }
        return (entries, latestPage.hasLater)
    }
}

enum SessionExcerptError: LocalizedError {
    case noSuchMessage(Int)

    var errorDescription: String? {
        switch self {
        case .noSuchMessage(let entryID): "The session has no message \(entryID)."
        }
    }
}
