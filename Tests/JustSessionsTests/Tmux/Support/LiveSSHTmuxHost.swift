import Foundation

@testable import JustSessions

enum LiveSSHTmuxHost {
    static let host = ProcessInfo.processInfo.environment["JUSTSESSIONS_LIVE_SSH_HOST"].flatMap { $0.isEmpty ? nil : $0 }

    @MainActor
    static func waitUntil(_ condition: () -> Bool) async -> Bool {
        for _ in 0..<80 {
            if condition() { return true }
            try? await Task.sleep(for: .milliseconds(250))
        }
        return condition()
    }

    /// Runs `command` on the host in `sh -l`, whose `~/.profile` gives it the PATH a tab's login shell has, so `tmux`
    /// is the one a tab there runs. With several tests connecting at once, sshd turns some connections away, which `ssh`
    /// reports as 255, so those are tried again.
    @discardableResult
    static func ssh(_ host: String, _ command: String, input: String = "") throws -> String {
        var result = try connect(to: host, running: command, input: input)
        for _ in 0..<4 where result.exitStatus == 255 {
            Thread.sleep(forTimeInterval: 0.5)
            result = try connect(to: host, running: command, input: input)
        }
        return result.output
    }

    private static func connect(to host: String, running command: String, input: String) throws -> (exitStatus: Int32, output: String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/ssh")
        process.arguments =
            ["-o", "BatchMode=yes", "-o", "RemoteCommand=none", "-o", "ServerAliveInterval=5", "-o", "ServerAliveCountMax=3"]
            + ["-T", host, "sh -lc \(ShellQuoting.quoted(command))"]
        let inputPipe = Pipe()
        let outputPipe = Pipe()
        process.standardInput = inputPipe
        process.standardOutput = outputPipe
        process.standardError = FileHandle.nullDevice
        try process.run()
        inputPipe.fileHandleForWriting.write(Data(input.utf8))
        try inputPipe.fileHandleForWriting.close()
        let output = outputPipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return (process.terminationStatus, String(decoding: output, as: UTF8.self))
    }

    static func readable(_ bytes: String) -> String {
        bytes.replacingOccurrences(of: "\u{1b}", with: " ESC")
    }
}
