import CoreServices
import Testing

@testable import JustSessions

struct FolderEventStreamTests {
    private let historyDone = FSEventStreamEventFlags(kFSEventStreamEventFlagHistoryDone)
    private let itemCreated = FSEventStreamEventFlags(kFSEventStreamEventFlagItemCreated)
    private let kernelDropped = FSEventStreamEventFlags(kFSEventStreamEventFlagKernelDropped)

    @Test func theEventThatEndsTheReplayIsNoChange() {
        #expect(FolderEventStream.batch(eventPaths: ["/Users/me/api"], eventFlags: [historyDone]) == nil)
    }

    @Test func changesBesideTheEndOfTheReplayStillArrive() throws {
        let batch = try #require(
            FolderEventStream.batch(eventPaths: ["/Users/me/api/src/", "/Users/me/api"], eventFlags: [0, historyDone]))
        #expect(batch.eventPaths == ["/Users/me/api/src/"])
        #expect(!batch.mayHaveMissedChanges)
    }

    @Test func droppedEventsMeanChangesMayHaveBeenMissed() throws {
        let batch = try #require(
            FolderEventStream.batch(eventPaths: ["/Users/me/api/src/", "/Users/me/api/"], eventFlags: [itemCreated, kernelDropped]))
        #expect(batch.mayHaveMissedChanges)
    }
}
