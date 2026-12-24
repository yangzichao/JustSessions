import Foundation
import Testing

@testable import JustSessions

struct PositionedFileReadingTests {
    @Test func readsAnywhereWithoutMovingTheHandle() throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appendingPathComponent("log")
        try Data("0123456789".utf8).write(to: file)
        let handle = try FileHandle(forReadingFrom: file)
        try handle.seek(toOffset: 2)

        #expect(try PositionedFileReading.read(handle, at: 4, upToCount: 3) == Data("456".utf8))
        #expect(try PositionedFileReading.read(handle, at: 8, upToCount: 100) == Data("89".utf8))
        #expect(try PositionedFileReading.read(handle, at: 50, upToCount: 4).isEmpty)
        #expect(try PositionedFileReading.read(handle, at: 0, upToCount: 0).isEmpty)
        #expect(try handle.offset() == 2)
    }

    @Test func anUnreadableFileThrows() throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appendingPathComponent("log")
        try Data("0123456789".utf8).write(to: file)
        let writeOnlyHandle = try FileHandle(forWritingTo: file)
        #expect(throws: POSIXError.self) { try PositionedFileReading.read(writeOnlyHandle, at: 0, upToCount: 4) }
    }
}
