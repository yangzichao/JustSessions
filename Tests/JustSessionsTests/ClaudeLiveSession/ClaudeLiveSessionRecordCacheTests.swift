import Foundation
import Testing

@testable import JustSessions

struct ClaudeLiveSessionRecordCacheTests {
    @Test func readsAFileAgainOnlyOnceItChanged() throws {
        let fixture = try Fixture()
        defer { fixture.tearDown() }
        try fixture.write(status: "busy")

        #expect(fixture.record()?.activity == .working)
        #expect(fixture.record()?.activity == .working)
        #expect(fixture.readCount == 1)

        try fixture.write(status: "waiting")

        #expect(fixture.record()?.activity == .needsInput(reportedReason: nil))
        #expect(fixture.readCount == 2)
    }

    @Test func readsAFileOfTheSameSizeAndDateThatReplacedIt() throws {
        let fixture = try Fixture()
        defer { fixture.tearDown() }
        let modificationDate = Date(timeIntervalSince1970: 1_790_000_000)
        try fixture.write(status: "busy", modificationDate: modificationDate)
        #expect(fixture.record()?.activity == .working)

        try fixture.write(status: "idle", modificationDate: modificationDate)

        #expect(fixture.record()?.activity == .idle)
    }

    @Test func seesAChangeOfTheSameSizeWrittenIntoTheFile() throws {
        let fixture = try Fixture()
        defer { fixture.tearDown() }
        try fixture.write(status: "busy")
        #expect(fixture.record()?.activity == .working)

        try fixture.write(status: "idle", inPlace: true)

        #expect(fixture.record()?.activity == .idle)
    }

    @Test func forgetsAFileThatIsGone() throws {
        let fixture = try Fixture()
        defer { fixture.tearDown() }
        try fixture.write(status: "busy")
        #expect(fixture.record() != nil)

        try FileManager.default.removeItem(at: fixture.file)

        #expect(fixture.record() == nil)
    }

    @Test func triesAFileItCouldNotReadAgain() throws {
        let fixture = try Fixture()
        defer { fixture.tearDown() }
        try Data(#"{"sessionId":"#.utf8).write(to: fixture.file)

        #expect(fixture.record() == nil)
        #expect(fixture.record() == nil)
        #expect(fixture.readCount == 2)
    }

    private final class Fixture {
        let directory: URL
        let file: URL
        private let cache = ClaudeLiveSessionRecordCache()
        private(set) var readCount = 0

        init() throws {
            directory = try makeTemporaryDirectory()
            file = directory.appendingPathComponent("4242.json")
        }

        func tearDown() {
            try? FileManager.default.removeItem(at: directory)
        }

        func write(status: String, modificationDate: Date? = nil, inPlace: Bool = false) throws {
            let json = #"{"sessionId":"70b71200-8814-4822-a2e5-24abf31f7cbd","status":"\#(status)"}"#
            try Data(json.utf8).write(to: file, options: inPlace ? [] : .atomic)
            if let modificationDate {
                try FileManager.default.setAttributes([.modificationDate: modificationDate], ofItemAtPath: file.path)
            }
        }

        func record() -> ClaudeLiveSessionRecord? {
            cache.record(inFile: file) { file in
                readCount += 1
                return (try? Data(contentsOf: file)).flatMap(ClaudeLiveSessionRecord.init(jsonData:))
            }
        }
    }
}
