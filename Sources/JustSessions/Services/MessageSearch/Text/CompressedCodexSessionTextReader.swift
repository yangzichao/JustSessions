import Foundation

/// Reads a compressed session's search text while decompressing it, so nothing is saved and read back.
enum CompressedCodexSessionTextReader {
    private struct Page {
        var records: [(Int, [TranscriptEntry])] = []
        var entryCount = 0
        var recordCount = 0
        var byteCount = 0
    }

    /// `nil` for a session that is plain, or that continues another one, whose file then has to be read first.
    static func read(_ file: URL, limits: TranscriptPageLimits) throws -> SessionMessageTextRead? {
        let file = CodexRolloutFile.current(for: file)
        guard CodexRolloutFile.isCompressed(file), let handle = try? FileHandle(forReadingFrom: file) else { return nil }
        let records = TranscriptRecordStream(
            maximumRecordByteCount: limits.maximumRecordByteCount, headByteCount: CodexTranscriptLineFilter.headByteCount,
            readNext: try ZstandardStreamDecoder(decoding: handle).decode)
        let decoder = TranscriptRecordDecoder(provider: .codex, maximumTextLength: limits.maximumTextLength, decodesImages: false)
        var entries: [SessionMessageText.Entry] = []
        var page = Page()
        var recordCount = 0
        var sourceByteCount: UInt64 = 0
        while let record = try records.next() {
            if recordCount == 0, continuesAnotherSession(record, in: file) { return nil }
            let (recordEntries, byteCount) = autoreleasepool { decoder.pageEntries(from: record) }
            if !recordEntries.isEmpty { page.records.append((recordCount, recordEntries)) }
            page.entryCount += recordEntries.count
            page.recordCount += 1
            page.byteCount += byteCount
            recordCount += 1
            sourceByteCount += UInt64(record.byteCount)
            if limits.areReached(entryCount: page.entryCount, recordCount: page.recordCount, byteCount: page.byteCount) {
                entries += try searchedEntries(in: page, limits: limits)
                page = Page()
            }
        }
        entries += try searchedEntries(in: page, limits: limits)
        return SessionMessageTextRead(
            text: SessionMessageText(entries: entries), resumeState: nil, resumed: false, decodedRecordCount: recordCount,
            sourceByteCount: sourceByteCount)
    }

    private static func continuesAnotherSession(_ firstRecord: TranscriptRecordStream.Record, in file: URL) -> Bool {
        guard let bytes = firstRecord.bytes else { return false }
        return CodexRolloutHead(start: Data(bytes.prefix(CodexRolloutHead.maximumByteCount)), of: file)?.historyBase != nil
    }

    private static func searchedEntries(in page: Page, limits: TranscriptPageLimits) throws -> [SessionMessageText.Entry] {
        try SessionMessageTextReader.searchedEntries(
            among: TranscriptPageAssembler.entries(in: page.records, maximumMergedToolCallCount: limits.maximumMergedToolCallCount))
    }
}
