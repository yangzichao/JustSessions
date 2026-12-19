import Foundation

@testable import JustSessions

/// The test's own tmux: this Mac's server, as the app starts it, or a stand-in for an SSH host's, which a tab's attach
/// script starts with the default socket and a `~/.tmux.conf`.
struct LocalTmuxHistoryTabHost: TmuxHistoryTabHost {
    let sessionHost: SessionHost
    let tabCommand: NativeCLICommand
    var projectPath: String { sandbox.project.path }
    private let sandbox: ThisMacTmuxSandbox

    static func thisMac(sessionName: String, keepsSelection: Bool) throws -> LocalTmuxHistoryTabHost? {
        try make(sessionHost: .thisMac) { sandbox, cli in
            sandbox.server.command(
                attachingTo: sessionName,
                running: sandbox.cliCommand(cli, extraEnvironment: TmuxHistoryCLI.environment(folder: sandbox.root.path)),
                keepsSelection: keepsSelection)
        }
    }

    static func sshHostStandIn(sessionName: String, keepsSelection: Bool) throws -> LocalTmuxHistoryTabHost? {
        try make(sessionHost: .ssh("devbox")) { sandbox, cli in
            let attachCommand = RemoteTmuxAttachScript.command(
                sessionName: sessionName,
                paneCommand: "exec \(ShellQuoting.quoted(cli.path))",
                sessionOptions: RemoteTmuxSessionOptions.setOptionCommands(
                    for: TmuxHistoryCLI.provider, usingHostPrefix: false, keepsSelection: keepsSelection))
            return sandbox.cliCommand(
                URL(fileURLWithPath: "/bin/sh"), arguments: ["-c", attachCommand],
                extraEnvironment: TmuxHistoryCLI.environment(folder: sandbox.root.path))
        }
    }

    private static func make(
        sessionHost: SessionHost, tabCommand: (ThisMacTmuxSandbox, _ cli: URL) throws -> NativeCLICommand
    ) throws -> LocalTmuxHistoryTabHost? {
        guard let sandbox = try ThisMacTmuxSandbox.make() else { return nil }
        let keyReader = try sandbox.writeExecutable(named: "key-reader", script: TmuxKeyboardReaderFixture.script)
        let cli = try sandbox.writeExecutable(
            named: TmuxHistoryCLI.provider.executableName, script: TmuxHistoryCLI.script(keyReaderPath: keyReader.path))
        return LocalTmuxHistoryTabHost(sessionHost: sessionHost, tabCommand: try tabCommand(sandbox, cli), sandbox: sandbox)
    }

    var keysTheCLIGot: String {
        (try? String(contentsOf: sandbox.root.appendingPathComponent("keys"), encoding: .utf8)) ?? ""
    }

    func run(_ shellCommand: String) {
        _ = BoundedProcessRunner.output(
            ofExecutable: "/bin/sh", arguments: ["-c", shellCommand],
            environment: sandbox.environment.merging(["SHELL": "/bin/sh"]) { $1 }, timeout: 10)
    }

    func setKeepsSelection(_ keepsSelection: Bool) {
        if sessionHost == .thisMac {
            sandbox.server.setKeepsSelection(keepsSelection)
        } else {
            run(RemoteTmuxCommands.setKeepsSelectionCommand(keepsSelection, on: "devbox"))
        }
    }

    func tmuxOutput(_ arguments: [String]) -> String {
        if sessionHost == .thisMac { return sandbox.tmuxOutput(arguments) }
        return BoundedProcessRunner.output(
            ofExecutable: sandbox.server.executablePath, arguments: arguments, environment: sandbox.environment, timeout: 10) ?? ""
    }

    func tearDown() {
        _ = tmuxOutput(["kill-server"])
        sandbox.tearDown()
    }
}
