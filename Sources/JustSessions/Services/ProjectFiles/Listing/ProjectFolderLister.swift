import Foundation

struct ProjectFolderLister: Sendable {
    let children: @Sendable (_ folderPath: String, _ host: SessionHost) async throws -> [ProjectFileEntry]

    init(children: @escaping @Sendable (_ folderPath: String, _ host: SessionHost) async throws -> [ProjectFileEntry]) {
        self.children = children
    }

    init(remoteRunner: RemoteHostCommandRunner = RemoteHostCommandRunner(cancelsWithTask: true)) {
        children = { folderPath, host in
            try await ProjectFileBackgroundWork.run {
                switch host {
                case .thisMac:
                    try ThisMacProjectFolderListing.children(of: folderPath)
                case .ssh(let destination):
                    try RemoteProjectFolderListing.children(of: folderPath, on: destination, runner: remoteRunner)
                }
            }
        }
    }
}

enum ProjectFileBackgroundWork {
    static func run<Value: Sendable>(_ work: @escaping @Sendable () throws -> Value) async throws -> Value {
        let task = Task.detached(priority: .userInitiated, operation: work)
        return try await withTaskCancellationHandler {
            try await task.value
        } onCancel: {
            task.cancel()
        }
    }
}
