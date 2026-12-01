import Foundation

enum ProjectChangesError: LocalizedError, Equatable {
    case notRepository
    case gitMissing(host: SessionHost)
    case missingFolder(String)
    case didNotFinish(host: SessionHost)
    case couldNotConnect(host: String)
    case failed(output: String)

    var errorDescription: String? {
        switch self {
        case .notRepository:
            AppLocalization.string("This project isn't in a Git repository.")
        case .gitMissing(.thisMac):
            AppLocalization.string("Git isn't installed on this Mac. Install it with `xcode-select --install` in Terminal.")
        case .gitMissing(.ssh(let destination)):
            AppLocalization.string("Git isn't installed on \(destination).")
        case .missingFolder(let folder):
            AppLocalization.string("The folder \(folder) no longer exists.")
        case .didNotFinish(.thisMac):
            AppLocalization.string("Git on this Mac did not finish within 30 seconds.")
        case .didNotFinish(.ssh(let destination)):
            AppLocalization.string("Git on \(destination) did not finish within 30 seconds.")
        case .couldNotConnect(let host):
            AppLocalization.string("Could not connect to \(host). Check that `ssh \(host)` works in Terminal.")
        case .failed(let output):
            AppLocalization.string("Git failed: \(output.trimmingCharacters(in: .whitespacesAndNewlines))")
        }
    }
}
