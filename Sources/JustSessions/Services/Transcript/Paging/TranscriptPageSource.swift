import Foundation

actor TranscriptPageSource {
    let file: URL
    let provider: ConversationProvider
    let sessionID: String?
    let isSubagentTranscript: Bool
    let limits: TranscriptPageLimits
    let decodesImages: Bool
    private(set) var fileIndex: TranscriptFileIndex?
    private var piRecordIndices: [Int]?
    private var pageLineage: UUID?
    private var codexLogOpener = CodexRolloutLogOpener()
    private(set) var earlierRecordCount = 0

    init(
        file: URL,
        provider: ConversationProvider,
        sessionID: String? = nil,
        isSubagentTranscript: Bool = false,
        limits: TranscriptPageLimits = TranscriptPageLimits(),
        decodesImages: Bool = true
    ) {
        self.file = file
        self.provider = provider
        self.sessionID = sessionID
        self.isSubagentTranscript = isSubagentTranscript
        self.limits = limits
        self.decodesImages = decodesImages
    }

    func read(
        _ request: TranscriptPageRequest, refreshIndex: Bool = false, limits pageLimits: TranscriptPageLimits? = nil,
        preparesMarkdown: Bool = true
    ) throws -> TranscriptPage {
        try Task.checkCancellation()
        let limits = pageLimits ?? self.limits
        let page = try readPage(request, refreshIndex: refreshIndex, limits: limits)
        return preparesMarkdown ? try page.preparingMarkdown() : page
    }

    func openCodexLog() throws -> TranscriptLog { try codexLogOpener.open(file) }

    private func readPage(_ request: TranscriptPageRequest, refreshIndex: Bool, limits: TranscriptPageLimits) throws -> TranscriptPage {
        if provider == .antigravity {
            return try AntigravityTranscriptPageSource.read(file, request: request, limits: limits)
        }
        if provider == .opencode {
            guard let sessionID else { throw OpenCodeDatabaseError.unreadable }
            return try OpenCodeTranscriptPageSource.read(file, sessionID: sessionID, request: request, limits: limits)
        }
        let log = provider == .codex ? try openCodexLog() : try TranscriptLog(file: file)
        let fingerprint = try log.fingerprint()
        let previousPiRecords = piRecordIndices
        if fileIndex == nil || refreshIndex || fileIndex?.fingerprint != fingerprint {
            let previousLineage = fileIndex?.contentLineage
            let updatedIndex = try TranscriptFileIndex.read(log, updating: fileIndex)
            if updatedIndex.fingerprint != fileIndex?.fingerprint { piRecordIndices = nil }
            fileIndex = updatedIndex
            earlierRecordCount = log.earlierByteCount == 0 ? 0 : updatedIndex.recordCount(before: log.earlierByteCount)
            if previousLineage != updatedIndex.contentLineage { pageLineage = updatedIndex.contentLineage }
            if !refreshIndex, let previousLineage, previousLineage != updatedIndex.contentLineage {
                throw TranscriptPagingError.sourceChanged
            }
        }
        let index = fileIndex!
        if provider == .pi, piRecordIndices == nil {
            let records = try TranscriptPiPageIndex.records(in: index, log: log, limits: self.limits)
            piRecordIndices = records
            // A Pi branch change appends bytes but replaces the logical conversation before its end.
            if let previousPiRecords, !previousPiRecords.elementsEqual(records.prefix(previousPiRecords.count)) {
                pageLineage = UUID()
                if !refreshIndex { throw TranscriptPagingError.sourceChanged }
            }
        }
        let recordIndices = piRecordIndices
        let earlierRecordCount = earlierRecordCount
        let recordCount = recordIndices?.count ?? index.lineStarts.count
        let decoder = TranscriptRecordDecoder(
            provider: provider,
            maximumTextLength: limits.maximumTextLength,
            isSubagentTranscript: isSubagentTranscript,
            decodesImages: decodesImages
        )
        let window = TranscriptRecordWindow(log: log, index: index, startsBackwards: request.readsBackwards)
        var page = try TranscriptPageReader.read(
            request, recordCount: recordCount, limits: limits,
            sourceID: { recordIndices?[$0] ?? $0 - earlierRecordCount },
            decode: { position in
                let record = recordIndices?[position] ?? position
                return try autoreleasepool {
                    let data = try window.record(at: record, maximumByteCount: limits.maximumRecordByteCount)
                    return try decoder.pageEntries(from: data) { byteCount in
                        try log.read(at: index.byteRange(at: record).lowerBound, upToCount: byteCount)
                    }
                }
            }
        )
        page.sourceLineage = pageLineage
        return page
    }
}
