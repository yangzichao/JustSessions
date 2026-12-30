import Foundation

/// A session's own records count from 0. Those of the logs it continues come before and count down from -1, so a
/// message keeps its id, and its bookmark, whether or not they can be found.
enum TranscriptPageIdentity {
    private static let partBitCount = 20
    static let partsPerRecord = 1 << partBitCount
    static func entryID(record: Int, part: Int) -> Int { record * partsPerRecord + part }
    static func record(for entryID: Int) -> Int { entryID >> partBitCount }
}

enum TranscriptPageRequest: Sendable, Equatable {
    case first
    case latest
    case before(Int)
    case after(Int)
    case around(Int)

    var readsBackwards: Bool {
        switch self {
        case .latest, .before: true
        case .first, .after, .around: false
        }
    }
}

struct TranscriptPage: Sendable {
    let entries: [TranscriptEntry]
    let records: Range<Int>
    let totalRecordCount: Int
    let decodedByteCount: Int
    let precedingSpeaker: Int?
    var sourceLineage: UUID? = nil

    var hasEarlier: Bool { records.lowerBound > 0 }
    var hasLater: Bool { records.upperBound < totalRecordCount }
}

struct TranscriptPageLimits: Sendable {
    var targetEntryCount = 80
    var maximumRecordCount = 256
    var targetByteCount = 1 << 20
    var maximumRecordByteCount = 16 << 20
    var maximumTextLength = 12_000
    var maximumMergedToolCallCount = 50

    func areReached(entryCount: Int, recordCount: Int, byteCount: Int) -> Bool {
        entryCount > 0
            && (entryCount >= targetEntryCount || recordCount >= maximumRecordCount || byteCount >= targetByteCount)
    }
}

enum TranscriptPagingError: LocalizedError {
    case sourceChanged

    var errorDescription: String? {
        AppLocalization.string("The session changed while it was being read. Try loading it again.")
    }
}
