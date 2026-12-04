import CoreServices
import Foundation

// fseventsd answers starting a stream and tearing it down synchronously, which took 11 to 360 ms each while it was
// busy, so each stream starts, delivers, and stops on this queue and hands its events to the main thread.
final class FolderEventStream: @unchecked Sendable {
    struct Batch: Sendable {
        let eventPaths: [String]
        let mayHaveMissedChanges: Bool
    }

    private static let queue = DispatchQueue(label: "dev.zichaoyang.justsessions.folder-events", qos: .utility)

    private let onBatch: @MainActor @Sendable (Batch) -> Void
    private var stream: FSEventStreamRef?

    init?(watching rootPath: String, latency: CFTimeInterval, onBatch: @escaping @MainActor @Sendable (Batch) -> Void) {
        self.onBatch = onBatch
        var context = FSEventStreamContext(
            version: 0, info: Unmanaged.passUnretained(self).toOpaque(), retain: nil, release: nil, copyDescription: nil)
        let flags = FSEventStreamCreateFlags(kFSEventStreamCreateFlagUseCFTypes | kFSEventStreamCreateFlagWatchRoot)
        // The stream starts later, on the queue; starting from the event current now still delivers a change made
        // in between.
        guard
            let stream = FSEventStreamCreate(
                kCFAllocatorDefault, Self.callback, &context, [rootPath] as CFArray, FSEventsGetCurrentEventId(), latency,
                flags)
        else { return nil }
        FSEventStreamSetDispatchQueue(stream, Self.queue)
        self.stream = stream
        Self.queue.async { [self] in
            guard let stream = self.stream, !FSEventStreamStart(stream) else { return }
            releaseStream()
        }
    }

    func stop() {
        Self.queue.async { [self] in releaseStream() }
    }

    private func releaseStream() {
        guard let stream else { return }
        FSEventStreamStop(stream)
        FSEventStreamInvalidate(stream)
        FSEventStreamRelease(stream)
        self.stream = nil
    }

    private static let flagsMeaningChangesWereMissed = FSEventStreamEventFlags(
        kFSEventStreamEventFlagMustScanSubDirs | kFSEventStreamEventFlagUserDropped | kFSEventStreamEventFlagKernelDropped
            | kFSEventStreamEventFlagRootChanged)

    // A stream started from an event ID ends replaying the events since then with one that names the watched folder.
    private static let historyDoneFlag = FSEventStreamEventFlags(kFSEventStreamEventFlagHistoryDone)

    static func batch(eventPaths: [String], eventFlags: [FSEventStreamEventFlags]) -> Batch? {
        let changes = zip(eventPaths, eventFlags).filter { $0.1 & historyDoneFlag == 0 }
        guard !changes.isEmpty else { return nil }
        return Batch(
            eventPaths: changes.map(\.0), mayHaveMissedChanges: changes.contains { $0.1 & flagsMeaningChangesWereMissed != 0 })
    }

    private static let callback: FSEventStreamCallback = { _, info, eventCount, eventPaths, eventFlags, _ in
        guard let info else { return }
        let paths = Unmanaged<CFArray>.fromOpaque(eventPaths).takeUnretainedValue() as? [String] ?? []
        guard let batch = batch(eventPaths: paths, eventFlags: Array(UnsafeBufferPointer(start: eventFlags, count: eventCount)))
        else { return }
        let onBatch = Unmanaged<FolderEventStream>.fromOpaque(info).takeUnretainedValue().onBatch
        DispatchQueue.main.async { MainActor.assumeIsolated { onBatch(batch) } }
    }
}
