import Foundation

extension ThisMacTmuxServer {
    /// Also true without a server, when nothing runs. A CLI's sandbox, such as Codex's, can keep tmux from its socket, which
    /// tmux says on standard error, or keep it from starting.
    var answersCommands: Bool {
        let answer = BoundedProcessRunner.result(
            ofExecutable: executablePath, arguments: ["-L", Self.socketName, "list-sessions"],
            environment: runtimeEnvironment(from: environment), includesStandardError: true, timeout: 10)
        guard let answer else { return false }
        return answer.exitStatus == 0
            || !["Operation not permitted", "Permission denied"].contains(where: answer.output.contains)
    }
}
