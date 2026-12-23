import Foundation
import Testing

@testable import JustSessions

struct FileStatusTests {
    /// Saved summaries are looked up by these values, so a different rounding would read every session again.
    @Test func matchesWhatFoundationReadsToTheLastBit() throws {
        let folder = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: folder) }

        for (index, time) in [0.0, 0.1, 1_734_567_890.123_456_7, 1_766_400_000.999_999_9].enumerated() {
            let file = folder.appendingPathComponent("session-\(index).jsonl")
            try Data(repeating: 1, count: 100 + index).write(to: file)
            try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSince1970: time)], ofItemAtPath: file.path)

            let status = try #require(FileStatus(of: file))
            let attributes = try FileManager.default.attributesOfItem(atPath: file.path)

            #expect(status.isRegularFile)
            #expect(status.byteCount == UInt64(100 + index))
            #expect(status.modificationDate == attributes[.modificationDate] as? Date)
            #expect(status.fileNumber == (attributes[.systemFileNumber] as? NSNumber)?.uint64Value)
            #expect(status.device == (attributes[.systemNumber] as? NSNumber)?.uint64Value)
        }
    }

    @Test func aFolderOrASymbolicLinkIsNotARegularFile() throws {
        let folder = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("session.jsonl")
        let link = folder.appendingPathComponent("link.jsonl")
        try Data("{}".utf8).write(to: file)
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: file)

        #expect(try #require(FileStatus(of: folder)).isRegularFile == false)
        #expect(try #require(FileStatus(of: link)).isRegularFile == false)
    }

    @Test func aMissingFileHasNoStatus() throws {
        let folder = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: folder) }

        #expect(FileStatus(of: folder.appendingPathComponent("missing.jsonl")) == nil)
    }
}
