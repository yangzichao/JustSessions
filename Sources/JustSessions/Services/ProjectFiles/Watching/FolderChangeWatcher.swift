import CoreServices
import Foundation

@MainActor
final class FolderChangeWatcher {
    struct Changes: Equatable {
        let folderPaths: Set<String>
        /// FSEvents dropped or merged events, or the watched folder itself moved: every folder may have changed.
        let mayHaveMissedChanges: Bool
    }

    static let latency: CFTimeInterval = 0.3

    let rootPath: String
    private let onChange: @MainActor (Changes) -> Void
    private nonisolated(unsafe) var stream: FSEventStreamRef?

    init?(watching rootPath: String, onChange: @escaping @MainActor (Changes) -> Void) {
        self.rootPath = rootPath
        self.onChange = onChange
        var context = FSEventStreamContext(
            version: 0, info: Unmanaged.passUnretained(self).toOpaque(), retain: nil, release: nil, copyDescription: nil)
        let flags = FSEventStreamCreateFlags(kFSEventStreamCreateFlagUseCFTypes | kFSEventStreamCreateFlagWatchRoot)
        guard
            let stream = FSEventStreamCreate(
                kCFAllocatorDefault, Self.callback, &context, [rootPath] as CFArray,
                FSEventStreamEventId(kFSEventStreamEventIdSinceNow), Self.latency, flags)
        else { return nil }
        FSEventStreamSetDispatchQueue(stream, .main)
        guard FSEventStreamStart(stream) else {
            FSEventStreamInvalidate(stream)
            FSEventStreamRelease(stream)
            return nil
        }
        self.stream = stream
    }

    deinit {
        Self.release(stream)
    }

    func stop() {
        Self.release(stream)
        stream = nil
    }

    /// FSEvents names a folder by its real path, with a final slash; a path under `/var` or `/tmp` starts with
    /// `/private`, which `ProjectLocation.key` leaves out.
    nonisolated static func folderPath(ofEventPath eventPath: String, watchedRootPath rootPath: String) -> String {
        var path = eventPath
        while path.count > 1, path.hasSuffix("/") { path.removeLast() }
        let privatePrefix = "/private"
        if path.hasPrefix(privatePrefix + "/"), !rootPath.hasPrefix(privatePrefix + "/") {
            path.removeFirst(privatePrefix.count)
        }
        return path
    }

    private static let flagsMeaningChangesWereMissed = FSEventStreamEventFlags(
        kFSEventStreamEventFlagMustScanSubDirs | kFSEventStreamEventFlagUserDropped | kFSEventStreamEventFlagKernelDropped
            | kFSEventStreamEventFlagRootChanged)

    private nonisolated static func release(_ stream: FSEventStreamRef?) {
        guard let stream else { return }
        FSEventStreamStop(stream)
        FSEventStreamInvalidate(stream)
        FSEventStreamRelease(stream)
    }

    private func deliver(eventPaths: [String], mayHaveMissedChanges: Bool) {
        let folderPaths = Set(eventPaths.map { Self.folderPath(ofEventPath: $0, watchedRootPath: rootPath) })
        onChange(Changes(folderPaths: folderPaths, mayHaveMissedChanges: mayHaveMissedChanges))
    }

    private static let callback: FSEventStreamCallback = { _, info, eventCount, eventPaths, eventFlags, _ in
        guard let info else { return }
        let watcherAddress = UInt(bitPattern: info)
        let paths = Unmanaged<CFArray>.fromOpaque(eventPaths).takeUnretainedValue() as? [String] ?? []
        let missedChanges = UnsafeBufferPointer(start: eventFlags, count: eventCount)
            .contains { $0 & flagsMeaningChangesWereMissed != 0 }
        // The stream delivers on the main queue (`FSEventStreamSetDispatchQueue` above).
        MainActor.assumeIsolated {
            guard let info = UnsafeMutableRawPointer(bitPattern: watcherAddress) else { return }
            Unmanaged<FolderChangeWatcher>.fromOpaque(info).takeUnretainedValue()
                .deliver(eventPaths: paths, mayHaveMissedChanges: missedChanges)
        }
    }
}
