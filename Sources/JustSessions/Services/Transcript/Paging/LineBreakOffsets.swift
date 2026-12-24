import Darwin

enum LineBreakOffsets {
    static func forEach(in bytes: UnsafeRawBufferPointer, _ body: (Int) -> Void) {
        guard let start = bytes.baseAddress else { return }
        var searchStart = 0
        while searchStart < bytes.count,
            let lineBreak = memchr(start + searchStart, Int32(UInt8(ascii: "\n")), bytes.count - searchStart)
        {
            let offset = start.distance(to: UnsafeRawPointer(lineBreak))
            body(offset)
            searchStart = offset + 1
        }
    }
}
