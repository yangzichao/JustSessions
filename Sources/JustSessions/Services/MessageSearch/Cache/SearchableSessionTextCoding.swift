import Foundation

extension SearchableSessionText {
    func encoded() -> Data {
        var data = Data()
        for numbers in [
            [entryIDs.count, textByteEndsBySegment.count], entryIDs, segmentEndsByEntry, textByteEndsBySegment, foldedByteEndsBySegment,
        ] {
            numbers.withUnsafeBytes { data.append(contentsOf: $0) }
        }
        data.append(textBytes)
        data.append(foldedBytes)
        return data
    }

    init?(decoding data: Data) {
        var rest = data
        guard let counts = rest.takeNumbers(2), let entryIDs = rest.takeNumbers(counts[0]),
            let segmentEndsByEntry = rest.takeNumbers(counts[0]),
            let textByteEndsBySegment = rest.takeNumbers(counts[1]), let foldedByteEndsBySegment = rest.takeNumbers(counts[1]),
            let textByteCount = textByteEndsBySegment.isEmpty ? 0 : textByteEndsBySegment.last, (0...rest.count).contains(textByteCount)
        else { return nil }
        self.init(
            entryIDs: entryIDs, segmentEndsByEntry: segmentEndsByEntry, textByteEndsBySegment: textByteEndsBySegment,
            foldedByteEndsBySegment: foldedByteEndsBySegment,
            textBytes: rest.prefix(textByteCount), foldedBytes: rest.dropFirst(textByteCount))
    }
}

extension Data {
    fileprivate mutating func takeNumbers(_ count: Int) -> [Int]? {
        guard (0...self.count / MemoryLayout<Int>.stride).contains(count) else { return nil }
        let byteCount = count * MemoryLayout<Int>.stride
        let numbers = [Int](unsafeUninitializedCapacity: count) { buffer, initializedCount in
            initializedCount = prefix(byteCount).copyBytes(to: buffer) / MemoryLayout<Int>.stride
        }
        self = dropFirst(byteCount)
        return numbers
    }
}
