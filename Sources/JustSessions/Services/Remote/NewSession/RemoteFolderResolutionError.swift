import Foundation

enum RemoteFolderResolutionError: LocalizedError, Equatable {
    case couldNotRun(host: String)
    case sshFailed(host: String)
    case missingFolder(host: String, folder: String)
    case couldNotCreateFolder(host: String, folder: String)

    var errorDescription: String? {
        switch self {
        case .couldNotRun(let host):
            AppLocalization.string("Looking up the folder on \(host) did not finish within 30 seconds.")
        case .sshFailed(let host):
            AppLocalization.string(
                "Could not connect to \(host). Check that `ssh \(host)` works in Terminal. If it asks for a password or a code, click Connect… on the host's heading first."
            )
        case .missingFolder(let host, let folder):
            AppLocalization.string("There is no folder \(folder) on \(host).")
        case .couldNotCreateFolder(let host, let folder):
            AppLocalization.string("Could not create the folder \(folder) on \(host). Check that you can write to its parent folder.")
        }
    }
}
