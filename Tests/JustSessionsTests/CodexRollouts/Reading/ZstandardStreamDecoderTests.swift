import Foundation
import Testing

@testable import JustSessions

struct ZstandardStreamDecoderTests {
    private static let text = Data((0..<40_000).map { "Line \($0) 先写 lexer\n" }.joined().utf8)

    @Test(arguments: [1_000, 65_536, 1 << 20, 1 << 24])
    func decodesTheSameBytesWhateverIsAskedForAtOnce(byteCount: Int) throws {
        let decoder = try Self.decoder(of: ZstandardCompression.compress(Self.text))

        var decoded = Data()
        while true {
            let chunk = try decoder.read(upToCount: byteCount)
            if chunk.isEmpty { break }
            #expect(chunk.count == min(byteCount, Self.text.count - decoded.count))
            decoded.append(chunk)
        }

        #expect(decoded == Self.text)
        #expect(try decoder.read(upToCount: byteCount).isEmpty)
    }

    @Test func framesOneAfterAnotherAreOneText() throws {
        let frames = [Data("first\n".utf8), Data(), Data("second\n".utf8)].map(ZstandardCompression.compress)
        #expect(try Self.decoder(of: Data(frames.joined())).read(upToCount: 1_000) == Data("first\nsecond\n".utf8))
    }

    @Test func anEmptyTextAndAnEmptyFileDecodeToNothing() throws {
        #expect(try Self.decoder(of: ZstandardCompression.compress(Data())).read(upToCount: 10).isEmpty)
        #expect(throws: ZstandardDecodingError.damaged) { try Self.decoder(of: Data()).read(upToCount: 10) }
    }

    @Test func aFileCutShortOrChangedIsReportedAsDamaged() throws {
        let compressed = ZstandardCompression.compress(Self.text)
        var changed = compressed
        changed[compressed.count / 2] ^= 0xFF

        for damaged in [compressed.dropLast(), compressed.prefix(compressed.count / 2), changed, Data("not compressed".utf8)] {
            #expect(throws: ZstandardDecodingError.damaged) {
                let decoder = try Self.decoder(of: Data(damaged))
                while try !decoder.read(upToCount: 1 << 20).isEmpty {}
            }
        }
    }

    private static func decoder(of compressed: Data) throws -> ZstandardStreamDecoder {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appendingPathComponent("rollout.jsonl.zst")
        try compressed.write(to: file)
        return try ZstandardStreamDecoder(decoding: FileHandle(forReadingFrom: file))
    }
}
