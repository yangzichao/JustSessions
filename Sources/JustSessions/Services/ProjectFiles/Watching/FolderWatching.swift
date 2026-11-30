@MainActor
protocol FolderWatch: AnyObject {
    var rootPath: String { get }
    func stop()
}

struct FolderWatching: Sendable {
    let start:
        @MainActor @Sendable (_ rootPath: String, _ onChange: @escaping @MainActor (FolderChangeWatcher.Changes) -> Void)
            -> (any FolderWatch)?

    static let fileSystemEvents = FolderWatching { rootPath, onChange in
        FolderChangeWatcher(watching: rootPath, onChange: onChange)
    }
}

extension FolderChangeWatcher: FolderWatch {}
