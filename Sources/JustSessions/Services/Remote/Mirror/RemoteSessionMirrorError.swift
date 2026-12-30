import Foundation

enum RemoteSessionMirrorError: LocalizedError, Equatable {
    case couldNotRun(host: String)
    case sshFailed(host: String, problem: SSHConnectionProblem)
    case rsyncMissingOnHost(host: String)
    case rsyncFailed(host: String, output: String)

    var errorDescription: String? {
        switch self {
        case .couldNotRun(let host):
            AppLocalization.string("Copying sessions from \(host) did not start or took longer than 10 minutes.")
        case .sshFailed(let host, let problem):
            problem.explanation(host: host)
        case .rsyncMissingOnHost(let host):
            AppLocalization.string("rsync is not installed on \(host). Install it there, then refresh.")
        case .rsyncFailed(let host, let output):
            AppLocalization.string("Copying sessions from \(host) failed: \(output)")
        }
    }
}
