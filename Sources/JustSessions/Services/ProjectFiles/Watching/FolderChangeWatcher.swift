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
    private nonisolated(unsafe) var events: FolderEventStream?

    init?(watching rootPath: String, onChange: @escaping @MainActor (Changes) -> Void) {
        self.rootPath = rootPath
        self.onChange = onChange
        guard
            let events = FolderEventStream(
                watching: rootPath, latency: Self.latency, onBatch: { [weak self] batch in self?.deliver(batch) })
        else { return nil }
        self.events = events
    }

    deinit {
        events?.stop()
    }

    func stop() {
        events?.stop()
        events = nil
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

    private func deliver(_ batch: FolderEventStream.Batch) {
        guard events != nil else { return }
        let folderPaths = Set(batch.eventPaths.map { Self.folderPath(ofEventPath: $0, watchedRootPath: rootPath) })
        onChange(Changes(folderPaths: folderPaths, mayHaveMissedChanges: batch.mayHaveMissedChanges))
    }
}
