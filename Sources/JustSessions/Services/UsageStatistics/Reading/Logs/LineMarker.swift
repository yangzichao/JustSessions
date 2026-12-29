import Darwin

/// Finds a marker in lines that rarely hold it, comparing 16 positions at once at two offsets whose bytes are rare in
/// JSON. macOS's `memmem` looks for the first byte, a quotation mark, and is six times slower on a transcript.
struct LineMarker: Sendable {
    private static let positionsComparedAtOnce = 16

    private let marker: [UInt8]
    private let firstRareOffset: Int
    private let secondRareOffset: Int

    init(_ marker: StaticString, rareBytes: (UInt8, UInt8)) {
        self.marker = Array(UnsafeBufferPointer(start: marker.utf8Start, count: marker.utf8CodeUnitCount))
        firstRareOffset = self.marker.firstIndex(of: rareBytes.0) ?? 0
        secondRareOffset = self.marker.lastIndex(of: rareBytes.1) ?? 0
    }

    func isFound(in line: UnsafeRawBufferPointer) -> Bool {
        guard let base = line.baseAddress else { return false }
        let firstRareBytes = SIMD16<UInt8>(repeating: marker[firstRareOffset])
        let secondRareBytes = SIMD16<UInt8>(repeating: marker[secondRareOffset])
        let endOfBlocks = line.count - marker.count - Self.positionsComparedAtOnce
        var position = 0
        while position <= endOfBlocks {
            let firstDifference = line.loadUnaligned(fromByteOffset: position + firstRareOffset, as: SIMD16<UInt8>.self) ^ firstRareBytes
            let secondDifference = line.loadUnaligned(fromByteOffset: position + secondRareOffset, as: SIMD16<UInt8>.self) ^ secondRareBytes
            if (firstDifference | secondDifference).min() == 0,
                memmem(base + position, Self.positionsComparedAtOnce + marker.count - 1, marker, marker.count) != nil
            {
                return true
            }
            position += Self.positionsComparedAtOnce
        }
        return memmem(base + position, line.count - position, marker, marker.count) != nil
    }
}
