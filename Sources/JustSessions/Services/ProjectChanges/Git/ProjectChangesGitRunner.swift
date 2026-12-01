import Foundation

struct ProjectChangesGitRunner: Sendable {
    static let timeout: TimeInterval = 30

    let run: @Sendable (_ script: String, _ arguments: [String], _ host: SessionHost) -> (exitStatus: Int32, output: String)?

    init(run: @escaping @Sendable (_ script: String, _ arguments: [String], _ host: SessionHost) -> (exitStatus: Int32, output: String)?) {
        self.run = run
    }

    init(remoteRunner: RemoteHostCommandRunner = RemoteHostCommandRunner(cancelsWithTask: true)) {
        run = { script, arguments, host in
            switch host {
            case .thisMac:
                BoundedProcessRunner.result(
                    ofExecutable: "/bin/sh", arguments: ["-c", script, "sh"] + arguments, environment: Self.thisMacEnvironment(),
                    timeout: Self.timeout, cancelsWithTask: true)
            case .ssh(let destination):
                remoteRunner.run(destination, ProjectChangesGitScripts.remoteCommand(script, arguments: arguments), Self.timeout)
            }
        }
    }

    func output(of script: String, arguments: [String], on host: SessionHost) throws -> String {
        guard let result = run(script, arguments, host) else {
            throw ProjectChangesError.didNotFinish(host: host)
        }
        switch result.exitStatus {
        case 0: return result.output
        case ProjectChangesGitScripts.missingFolderExitStatus: throw ProjectChangesError.missingFolder(arguments.first ?? "")
        case ProjectChangesGitScripts.gitMissingExitStatus: throw ProjectChangesError.gitMissing(host: host)
        case ProjectChangesGitScripts.notRepositoryExitStatus: throw ProjectChangesError.notRepository
        case RemoteHostCommandRunner.connectionFailureExitStatus where host.sshDestination != nil:
            throw ProjectChangesError.couldNotConnect(host: host.sshDestination ?? "")
        default: throw ProjectChangesError.failed(output: result.output)
        }
    }

    /// Finder and the Dock start the app with launchd's short PATH, which misses a Homebrew Git.
    private static func thisMacEnvironment() -> [String: String] {
        var environment = ProcessInfo.processInfo.environment
        environment["PATH"] = CLISearchDirectories.standard(inheritedEnvironment: environment).joined(separator: ":")
        return environment
    }
}
