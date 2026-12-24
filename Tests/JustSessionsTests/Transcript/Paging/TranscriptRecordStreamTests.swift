import Foundation
import Testing

@testable import JustSessions

struct TranscriptRecordStreamTests {
    private struct ReadRecord: Equatable {
        let bytes: Data?
        let head: Data
        let byteCount: Int
    }

    private static let headByteCount = 16

    private static func records(
        in contents: Data, maximumRecordByteCount: Int = 4_000, chunkByteCount: Int, readAtMost: Int = .max
    ) throws -> [ReadRecord] {
        var position = 0
        let stream = TranscriptRecordStream(
            maximumRecordByteCount: maximumRecordByteCount, headByteCount: headByteCount, chunkByteCount: chunkByteCount
        ) { output in
            #expect(!output.isEmpty)
            let count = min(output.count, readAtMost, contents.count - position)
            output.copyBytes(from: contents[position..<position + count])
            position += count
            return count
        }
        var records: [ReadRecord] = []
        while let record = try stream.next() {
            records.append(ReadRecord(bytes: record.bytes.map { Data($0) }, head: Data(record.head), byteCount: record.byteCount))
        }
        #expect(try stream.next() == nil)
        return records
    }

    private static func recordsByIndex(of contents: Data, maximumRecordByteCount: Int) throws -> [ReadRecord] {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appendingPathComponent("session.jsonl")
        try contents.write(to: file)
        let index = try TranscriptFileIndex.read(file)
        return index.lineStarts.indices.map { number in
            let range = index.byteRange(at: number)
            let record = contents[Int(range.lowerBound)..<Int(range.upperBound)]
            return ReadRecord(
                bytes: record.count <= maximumRecordByteCount ? Data(record) : nil, head: Data(record.prefix(headByteCount)),
                byteCount: record.count)
        }
    }

    @Test(arguments: [17, 64, 1_000, 100_000], [1, 13, Int.max])
    func handsOutTheRecordsTheIndexFinds(chunkByteCount: Int, readAtMost: Int) throws {
        var generator = SeededRandomNumberGenerator(seed: 0x51DE)
        for endsWithLineBreak in [true, false] {
            let lengths = (0..<120).map { number in
                switch number % 10 {
                case 0: 0
                case 1: Int.random(in: 3_990...4_010, using: &generator)
                case 2: Int.random(in: 4_001...12_000, using: &generator)
                default: Int.random(in: 1...300, using: &generator)
                }
            }
            var contents = Data()
            for length in lengths {
                contents.append(contentsOf: (0..<length).map { _ in UInt8.random(in: 32...126, using: &generator) })
                contents.append(UInt8(ascii: "\n"))
            }
            if !endsWithLineBreak { contents.append(Data("unfinished".utf8)) }

            let read = try Self.records(in: contents, chunkByteCount: chunkByteCount, readAtMost: readAtMost)

            #expect(read == (try Self.recordsByIndex(of: contents, maximumRecordByteCount: 4_000)))
            #expect(read.contains { $0.bytes == nil })
        }
    }

    @Test(arguments: [3_999, 4_000, 4_001])
    func theLastRecordMayBeAsLongAsTheLimit(byteCount: Int) throws {
        let contents = Data(repeating: UInt8(ascii: "x"), count: byteCount)
        let read = try #require(try Self.records(in: contents, chunkByteCount: 1_000).first)
        #expect(read.byteCount == byteCount)
        #expect(read.bytes == (byteCount <= 4_000 ? contents : nil))
    }

    @Test func nothingHasNoRecords() throws {
        #expect(try Self.records(in: Data(), chunkByteCount: 100).isEmpty)
    }

    @Test func aFailedReadIsPassedOn() {
        let stream = TranscriptRecordStream(maximumRecordByteCount: 100, headByteCount: 16) { _ in
            throw ZstandardDecodingError.damaged
        }
        #expect(throws: ZstandardDecodingError.damaged) { try stream.next() }
    }
}
