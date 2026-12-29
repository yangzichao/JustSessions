extension Slice<UnsafeRawBufferPointer> {
    mutating func skip(_ expected: StaticString) -> Bool {
        let expectedBytes = UnsafeBufferPointer(start: expected.utf8Start, count: expected.utf8CodeUnitCount)
        guard starts(with: expectedBytes) else { return false }
        self = dropFirst(expectedBytes.count)
        return true
    }

    mutating func skipUnnested(to marker: StaticString) -> Bool {
        var rest = self
        while let byte = rest.first {
            if byte == marker.utf8Start.pointee, rest.skip(marker) {
                self = rest
                return true
            }
            guard byte != UInt8(ascii: "{"), byte != UInt8(ascii: "[") else { return false }
            rest = rest.dropFirst()
        }
        return false
    }

    mutating func takePlainString() -> Self? {
        guard let end = firstIndex(where: { $0 == UInt8(ascii: "\"") || $0 == UInt8(ascii: "\\") }), self[end] == UInt8(ascii: "\"")
        else { return nil }
        let string = self[..<end]
        self = self[index(after: end)...]
        return string
    }
}
