import Darwin

/// Goes through a session's records in order, reading its bytes once.
final class TranscriptRecordStream {
    struct Record {
        /// Good until the next record is read, and `nil` for a record that is too large to read.
        let bytes: UnsafeRawBufferPointer?
        let head: UnsafeRawBufferPointer
        let byteCount: Int
    }

    private let maximumRecordByteCount: Int
    private let headByteCount: Int
    private let readNext: (UnsafeMutableRawBufferPointer) throws -> Int
    private var buffer: UnsafeMutableRawBufferPointer
    private var filledByteCount = 0
    private var recordStart = 0
    private var searchStart = 0
    private var droppedByteCount = 0
    private var isAtEnd = false

    init(
        maximumRecordByteCount: Int, headByteCount: Int, chunkByteCount: Int = 1 << 20,
        readNext: @escaping (UnsafeMutableRawBufferPointer) throws -> Int
    ) {
        precondition(chunkByteCount > headByteCount)
        self.maximumRecordByteCount = maximumRecordByteCount
        self.headByteCount = headByteCount
        self.readNext = readNext
        buffer = .allocate(byteCount: chunkByteCount, alignment: 1)
    }

    deinit { buffer.deallocate() }

    func next() throws -> Record? {
        while true {
            if let end = endOfRecord() { return takeRecord(endingAt: end) }
            if isAtEnd { return recordStart < filledByteCount ? takeRecord(endingAt: filledByteCount) : nil }
            try Task.checkCancellation()
            moveUnfinishedRecordToStart()
            if droppedByteCount > 0 || filledByteCount > maximumRecordByteCount { dropAllButHead() }
            if filledByteCount == buffer.count { grow() }
            searchStart = filledByteCount
            let byteCount = try readNext(UnsafeMutableRawBufferPointer(rebasing: buffer[filledByteCount...]))
            filledByteCount += byteCount
            isAtEnd = byteCount == 0
        }
    }

    private func endOfRecord() -> Int? {
        guard searchStart < filledByteCount, let start = buffer.baseAddress,
            let lineBreak = memchr(start + searchStart, Int32(UInt8(ascii: "\n")), filledByteCount - searchStart)
        else { return nil }
        return start.distance(to: lineBreak) + 1
    }

    private func takeRecord(endingAt end: Int) -> Record {
        let record = UnsafeRawBufferPointer(rebasing: buffer[recordStart..<end])
        let byteCount = droppedByteCount + record.count
        recordStart = end
        searchStart = end
        droppedByteCount = 0
        return Record(
            bytes: byteCount <= maximumRecordByteCount ? record : nil,
            head: UnsafeRawBufferPointer(rebasing: record.prefix(headByteCount)), byteCount: byteCount)
    }

    private func moveUnfinishedRecordToStart() {
        guard recordStart > 0, let start = buffer.baseAddress else { return }
        filledByteCount -= recordStart
        memmove(start, start + recordStart, filledByteCount)
        recordStart = 0
    }

    private func dropAllButHead() {
        let keptByteCount = min(headByteCount, filledByteCount)
        droppedByteCount += filledByteCount - keptByteCount
        filledByteCount = keptByteCount
    }

    private func grow() {
        let grown = UnsafeMutableRawBufferPointer.allocate(byteCount: min(buffer.count * 2, maximumRecordByteCount + 1), alignment: 1)
        grown.copyMemory(from: UnsafeRawBufferPointer(buffer))
        buffer.deallocate()
        buffer = grown
    }
}
