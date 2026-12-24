import Darwin
import Foundation

struct SearchableSessionText: Sendable {
    private static let segmentSeparatorNoTypedQueryHolds: UInt8 = 0

    let entryIDs: [Int]
    let segmentEndsByEntry: [Int]
    let textByteEndsBySegment: [Int]
    let foldedByteEndsBySegment: [Int]
    let textBytes: Data
    let foldedBytes: Data

    init(_ text: SessionMessageText) {
        var entryIDs: [Int] = []
        var segmentEndsByEntry: [Int] = []
        var textByteEndsBySegment: [Int] = []
        var foldedByteEndsBySegment: [Int] = []
        var textBytes = Data()
        var foldedBytes = Data()
        for entry in text.entries {
            for segment in entry.segments {
                textBytes.append(contentsOf: segment.utf8)
                textByteEndsBySegment.append(textBytes.count)
                SessionMessageFolding.append(segment, to: &foldedBytes)
                foldedBytes.append(Self.segmentSeparatorNoTypedQueryHolds)
                foldedByteEndsBySegment.append(foldedBytes.count)
            }
            entryIDs.append(entry.id)
            segmentEndsByEntry.append(textByteEndsBySegment.count)
        }
        self.entryIDs = entryIDs
        self.segmentEndsByEntry = segmentEndsByEntry
        self.textByteEndsBySegment = textByteEndsBySegment
        self.foldedByteEndsBySegment = foldedByteEndsBySegment
        self.textBytes = textBytes
        self.foldedBytes = foldedBytes
    }

    init?(
        entryIDs: [Int], segmentEndsByEntry: [Int], textByteEndsBySegment: [Int], foldedByteEndsBySegment: [Int], textBytes: Data,
        foldedBytes: Data
    ) {
        guard entryIDs.count == segmentEndsByEntry.count, textByteEndsBySegment.count == foldedByteEndsBySegment.count,
            Self.areEnds(segmentEndsByEntry, of: textByteEndsBySegment.count), Self.areEnds(textByteEndsBySegment, of: textBytes.count),
            Self.areEnds(foldedByteEndsBySegment, of: foldedBytes.count)
        else { return nil }
        self.entryIDs = entryIDs
        self.segmentEndsByEntry = segmentEndsByEntry
        self.textByteEndsBySegment = textByteEndsBySegment
        self.foldedByteEndsBySegment = foldedByteEndsBySegment
        self.textBytes = textBytes
        self.foldedBytes = foldedBytes
    }

    var text: SessionMessageText {
        var firstSegment = 0
        return SessionMessageText(
            entries: zip(entryIDs, segmentEndsByEntry).map { id, end in
                defer { firstSegment = end }
                return SessionMessageText.Entry(id: id, segments: (firstSegment..<end).map(segment))
            })
    }

    func firstMatch(of query: SessionMessageQuery) -> SessionMessageMatch? {
        foldedBytes.withUnsafeBytes { haystack in
            query.foldedBytes.withUnsafeBytes { needle in
                guard let haystackStart = haystack.baseAddress, let needleStart = needle.baseAddress else { return nil }
                var searchStart = 0
                while searchStart < haystack.count,
                    let found = memmem(haystackStart + searchStart, haystack.count - searchStart, needleStart, needle.count)
                {
                    let number = Self.number(
                        ofPartHolding: haystackStart.distance(to: UnsafeRawPointer(found)), in: foldedByteEndsBySegment)
                    let segment = segment(number)
                    if let range = TranscriptTextSearch.firstRange(of: query.text, in: segment) {
                        return SessionMessageMatch(
                            entryID: entryIDs[Self.number(ofPartHolding: number, in: segmentEndsByEntry)],
                            snippet: SessionMessageSnippet(segment: segment, match: range))
                    }
                    searchStart = foldedByteEndsBySegment[number]
                }
                return nil
            }
        }
    }

    private func segment(_ number: Int) -> String {
        let start = textBytes.startIndex + (number == 0 ? 0 : textByteEndsBySegment[number - 1])
        return String(decoding: textBytes[start..<textBytes.startIndex + textByteEndsBySegment[number]], as: UTF8.self)
    }

    private static func areEnds(_ ends: [Int], of count: Int) -> Bool {
        var previous = 0
        for end in ends {
            guard end >= previous else { return false }
            previous = end
        }
        return previous == count
    }

    private static func number(ofPartHolding offset: Int, in ends: [Int]) -> Int {
        var lower = 0
        var upper = ends.count
        while lower < upper {
            let middle = lower + (upper - lower) / 2
            if ends[middle] <= offset { lower = middle + 1 } else { upper = middle }
        }
        return lower
    }
}
