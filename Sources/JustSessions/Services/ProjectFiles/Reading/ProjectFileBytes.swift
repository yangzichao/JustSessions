import Foundation

struct ProjectFileBytes: Equatable, Sendable {
    let data: Data
    let byteCount: Int64

    var isWhole: Bool { Int64(data.count) >= byteCount }
}

enum ProjectFileReadingError: LocalizedError, Equatable {
    case missingFile(String)
    case noPermission(String)
    case didNotFinish(host: String)
    case couldNotConnect(host: String)
    case failed(host: String, output: String)

    var errorDescription: String? {
        switch self {
        case .missingFile(let path):
            AppLocalization.string("The file \(path) no longer exists.")
        case .noPermission(let path):
            AppLocalization.string("JustSessions isn't allowed to read \(path).")
        case .didNotFinish(let host):
            AppLocalization.string("Reading the file on \(host) did not finish in time.")
        case .couldNotConnect(let host):
            AppLocalization.string("Could not connect to \(host). Check that `ssh \(host)` works in Terminal.")
        case .failed(let host, let output):
            AppLocalization.string("Could not read the file on \(host): \(output.trimmingCharacters(in: .whitespacesAndNewlines))")
        }
    }
}
