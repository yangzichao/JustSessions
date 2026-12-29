import Darwin

/// Grows to hold the longest line, such as one with an image.
struct LineBuffer {
    private var bytes: UnsafeMutableRawBufferPointer
    private var filledByteCount = 0
    private var byteCountWithoutLineBreak = 0
    private var takenByteCount = 0

    init(byteCount: Int) {
        bytes = .allocate(byteCount: byteCount, alignment: 16)
    }

    func deallocate() { bytes.deallocate() }

    var unfinishedLine: UnsafeRawBufferPointer { UnsafeRawBufferPointer(rebasing: bytes[takenByteCount..<filledByteCount]) }

    /// False at the end of the stream.
    mutating func fill(from stream: UsageLogStream) throws -> Bool {
        if filledByteCount == bytes.count { grow() }
        let readByteCount = try stream.read(into: UnsafeMutableRawBufferPointer(rebasing: bytes[filledByteCount...]))
        filledByteCount += readByteCount
        return readByteCount > 0
    }

    /// The returned bytes, and each line, point into the buffer until `discardTakenLines`.
    mutating func takeCompleteLines(_ body: (UnsafeRawBufferPointer) -> Void) -> UnsafeRawBufferPointer {
        guard let base = bytes.baseAddress else { return UnsafeRawBufferPointer(start: nil, count: 0) }
        var searchStart = byteCountWithoutLineBreak
        while let lineBreak = memchr(base + searchStart, Int32(UInt8(ascii: "\n")), filledByteCount - searchStart) {
            let lineEnd = UnsafeRawPointer(lineBreak) - UnsafeRawPointer(base)
            if lineEnd > takenByteCount { body(UnsafeRawBufferPointer(rebasing: bytes[takenByteCount..<lineEnd])) }
            takenByteCount = lineEnd + 1
            searchStart = takenByteCount
        }
        return UnsafeRawBufferPointer(rebasing: bytes[..<takenByteCount])
    }

    mutating func discardTakenLines() {
        filledByteCount -= takenByteCount
        if takenByteCount > 0, filledByteCount > 0, let base = bytes.baseAddress {
            memmove(base, base + takenByteCount, filledByteCount)
        }
        takenByteCount = 0
        byteCountWithoutLineBreak = filledByteCount
    }

    private mutating func grow() {
        let larger = UnsafeMutableRawBufferPointer.allocate(byteCount: bytes.count * 2, alignment: 16)
        larger.copyMemory(from: UnsafeRawBufferPointer(rebasing: bytes[..<filledByteCount]))
        bytes.deallocate()
        bytes = larger
    }
}
