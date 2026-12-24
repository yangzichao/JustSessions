import Foundation
import Testing

@testable import JustSessions

struct TranscriptRecordWindowTests {
    private func withLog(
        _ records: [Data], _ body: (TranscriptLog, TranscriptFileIndex) throws -> Void
    ) throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appendingPathComponent("session.jsonl")
        try Data(records.joined()).write(to: file)
        let log = try TranscriptLog(file: file)
        try body(log, try TranscriptFileIndex.read(log, updating: nil))
    }

    private static func record(_ number: Int, byteCount: Int) -> Data {
        Data("\(number) ".utf8) + Data(repeating: UInt8(ascii: "x"), count: byteCount) + Data("\n".utf8)
    }

    @Test(arguments: [true, false])
    func recordsReadInAnyOrderAreWhole(startsBackwards: Bool) throws {
        var generator = SeededRandomNumberGenerator(seed: 0x317D)
        let records = (0..<200).map { number in
            Self.record(number, byteCount: number % 50 == 7 ? 3 << 20 : Int.random(in: 0..<60_000, using: &generator))
        }
        try withLog(records) { log, index in
            #expect(index.lineStarts.count == records.count)
            let orders: [[Int]] = [
                Array(records.indices), records.indices.reversed(), records.indices.shuffled(using: &generator),
            ]
            for order in orders {
                let window = TranscriptRecordWindow(log: log, index: index, startsBackwards: startsBackwards)
                for record in order {
                    let read = try window.record(at: record, maximumByteCount: 16 << 20)
                    #expect(read == records[record])
                }
            }
        }
    }

    @Test func aRecordOverTheLimitIsLeftOutAndTheNextOneIsStillRead() throws {
        let records = [Self.record(0, byteCount: 10), Self.record(1, byteCount: 5_000), Self.record(2, byteCount: 10)]
        try withLog(records) { log, index in
            let window = TranscriptRecordWindow(log: log, index: index)
            let read = try records.indices.map { try window.record(at: $0, maximumByteCount: 100) }
            #expect(read == [records[0], nil, records[2]])
        }
    }

    @Test func aFileCutShortSinceItWasIndexedCountsAsChanged() throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appendingPathComponent("session.jsonl")
        try Data("first\nsecond\n".utf8).write(to: file)
        let log = try TranscriptLog(file: file)
        let index = try TranscriptFileIndex.read(log, updating: nil)
        try FileHandle(forWritingTo: file).truncate(atOffset: 3)

        #expect(throws: TranscriptPagingError.self) {
            try TranscriptRecordWindow(log: log, index: index).record(at: 0, maximumByteCount: 100)
        }
    }
}
