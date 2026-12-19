import Foundation

@testable import JustSessions

/// The host named by `JUSTSESSIONS_LIVE_SSH_HOST`, over a real `ssh`.
struct LiveSSHTmuxHistoryTabHost: TmuxHistoryTabHost {
    let sessionHost: SessionHost
    let projectPath = "/tmp/justsessions-live-history-\(UUID().uuidString)"
    let tabCommand: NativeCLICommand
    private let host: String
    private let sessionName: String

    init(host: String, sessionName: String, keepsSelection: Bool) throws {
        self.host = host
        self.sessionName = sessionName
        sessionHost = .ssh(host)
        try LiveSSHTmuxHost.ssh(
            host, "mkdir -p \(projectPath) && cat > \(projectPath)/key-reader && chmod +x \(projectPath)/key-reader",
            input: TmuxKeyboardReaderFixture.script)
        try LiveSSHTmuxHost.ssh(
            host, "cat > \(projectPath)/cli", input: TmuxHistoryCLI.script(keyReaderPath: "\(projectPath)/key-reader"))
        let environment = TmuxHistoryCLI.environment(folder: projectPath).map { "\($0.key)=\($0.value)" }.sorted()
        tabCommand = RemoteCLICommandBuilder().command(
            host: host, provider: TmuxHistoryCLI.provider, projectPath: projectPath, arguments: [], tmuxSessionName: sessionName,
            usesHostTmuxPrefix: false, keepsTmuxSelection: keepsSelection,
            startCommand: "\(environment.joined(separator: " ")) sh \(projectPath)/cli")
    }

    var keysTheCLIGot: String { (try? LiveSSHTmuxHost.ssh(host, "cat \(projectPath)/keys")) ?? "" }

    func run(_ shellCommand: String) { _ = try? LiveSSHTmuxHost.ssh(host, shellCommand) }

    func setKeepsSelection(_ keepsSelection: Bool) {
        run(RemoteTmuxCommands.setKeepsSelectionCommand(keepsSelection, on: host))
    }

    func tmuxOutput(_ arguments: [String]) -> String {
        (try? LiveSSHTmuxHost.ssh(host, "tmux " + arguments.map(ShellQuoting.quoted).joined(separator: " "))) ?? ""
    }

    func tearDown() {
        _ = try? LiveSSHTmuxHost.ssh(
            host, "tmux set-option -su set-clipboard; tmux kill-session -t =\(sessionName) 2>/dev/null; rm -rf \(projectPath)")
    }
}
