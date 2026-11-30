@testable import JustSessions

extension FolderWatching {
    static let off = FolderWatching { _, _ in nil }
}

@MainActor
final class FakeFolderWatching {
    private final class Watch: FolderWatch {
        let rootPath: String
        let onChange: @MainActor (FolderChangeWatcher.Changes) -> Void
        private(set) var isStopped = false

        init(rootPath: String, onChange: @escaping @MainActor (FolderChangeWatcher.Changes) -> Void) {
            self.rootPath = rootPath
            self.onChange = onChange
        }

        func stop() {
            isStopped = true
        }
    }

    private var watches: [Watch] = []

    var watchedRootPaths: [String] {
        watches.filter { !$0.isStopped }.map(\.rootPath)
    }

    var folderWatching: FolderWatching {
        FolderWatching { [self] rootPath, onChange in
            let watch = Watch(rootPath: rootPath, onChange: onChange)
            watches.append(watch)
            return watch
        }
    }

    func reportChange(in folderPath: String) {
        for watch in watches where !watch.isStopped {
            watch.onChange(FolderChangeWatcher.Changes(folderPaths: [folderPath], mayHaveMissedChanges: false))
        }
    }
}
