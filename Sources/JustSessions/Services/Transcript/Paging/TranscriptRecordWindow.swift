import Foundation

final class TranscriptRecordWindow {
    private static let byteCount: UInt64 = 1 << 20

    private let log: TranscriptLog
    private let index: TranscriptFileIndex
    private let startsBackwards: Bool
    private var bytes = Data()
    private var range: Range<UInt64>?

    init(log: TranscriptLog, index: TranscriptFileIndex, startsBackwards: Bool = false) {
        self.log = log
        self.index = index
        self.startsBackwards = startsBackwards
    }

    func record(at record: Int, maximumByteCount: Int) throws -> Data? {
        let wanted = index.byteRange(at: record)
        guard wanted.count <= maximumByteCount else { return nil }
        let window = try window(holding: wanted)
        let start = bytes.startIndex + Int(wanted.lowerBound - window.lowerBound)
        return bytes[start..<start + wanted.count]
    }

    private func window(holding wanted: Range<UInt64>) throws -> Range<UInt64> {
        if let range, range.lowerBound <= wanted.lowerBound, wanted.upperBound <= range.upperBound { return range }
        let readsBackwards = range.map { wanted.lowerBound < $0.lowerBound } ?? startsBackwards
        let window =
            readsBackwards
            ? min(wanted.lowerBound, wanted.upperBound - min(wanted.upperBound, Self.byteCount))..<wanted.upperBound
            : wanted.lowerBound..<max(wanted.upperBound, min(index.byteCount, wanted.lowerBound + Self.byteCount))
        range = nil
        bytes = try log.read(at: window.lowerBound, upToCount: window.count)
        guard bytes.count == window.count else { throw TranscriptPagingError.sourceChanged }
        range = window
        return window
    }
}
