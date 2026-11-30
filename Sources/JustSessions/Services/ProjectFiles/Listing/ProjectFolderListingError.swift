import Foundation

enum ProjectFolderListingError: LocalizedError, Equatable {
    case missingFolder(String)
    case noPermission(String)
    case didNotFinish(host: String)
    case couldNotConnect(host: String)
    case failed(host: String, output: String)

    var errorDescription: String? {
        switch self {
        case .missingFolder(let folder):
            AppLocalization.string("The folder \(folder) no longer exists.")
        case .noPermission(let folder):
            AppLocalization.string("JustSessions isn't allowed to read \(folder).")
        case .didNotFinish(let host):
            AppLocalization.string("Listing the folder on \(host) did not finish within 30 seconds.")
        case .couldNotConnect(let host):
            AppLocalization.string("Could not connect to \(host). Check that `ssh \(host)` works in Terminal.")
        case .failed(let host, let output):
            AppLocalization.string("Could not list the folder on \(host): \(output.trimmingCharacters(in: .whitespacesAndNewlines))")
        }
    }
}
