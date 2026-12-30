import Foundation

struct TranscriptRecordDecoder {
    let provider: ConversationProvider
    let maximumTextLength: Int
    var isSubagentTranscript = false
    var decodesImages = true
    private let jsonDecoder = JSONDecoder()

    func pageEntries(from data: Data?, head: (_ byteCount: Int) throws -> Data) rethrows -> ([TranscriptEntry], Int) {
        if data == nil, provider == .codex {
            let recordStart = try head(CodexTranscriptLineFilter.headByteCount)
            if CodexTranscriptLineFilter.verdict(on: recordStart) != .needsParsing { return (entries(from: recordStart), 0) }
        }
        return (entries(from: data), data?.count ?? 0)
    }

    func pageEntries(from record: TranscriptRecordStream.Record) -> ([TranscriptEntry], Int) {
        let data = record.bytes.map { bytes in
            Data(bytesNoCopy: UnsafeMutableRawPointer(mutating: bytes.baseAddress!), count: bytes.count, deallocator: .none)
        }
        return pageEntries(from: data) { Data(record.head.prefix($0)) }
    }

    func entries(from data: Data?) -> [TranscriptEntry] {
        guard let data else {
            return [TranscriptEntry(id: 0, content: .note(TranscriptBuilder.recordTooLargeNoteText), timestamp: nil, startsTurn: false)]
        }
        var builder = TranscriptBuilder(maximumEntryCount: .max, maximumTextLength: maximumTextLength)
        builder.decodesImages = decodesImages
        switch provider {
        case .claude:
            JSONDocumentParser.withRoot(of: data) { record in
                ClaudeTranscriptReader(includesSidechains: isSubagentTranscript).append(record, to: &builder)
            }
        case .codex:
            CodexTranscriptReader().append(line: data, to: &builder)
        case .kiro:
            guard let record = ConversationMetadata.object(from: data) else { return [] }
            KiroTranscriptReader().append(record, to: &builder)
        case .pi:
            if let entry = try? jsonDecoder.decode(PiSessionEntry.self, from: data) {
                PiTranscriptReader().append(entry, to: &builder)
            }
        default: break
        }
        return builder.build().entries
    }
}
