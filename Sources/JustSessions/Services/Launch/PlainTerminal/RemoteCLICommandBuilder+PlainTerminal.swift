import Foundation

extension RemoteCLICommandBuilder {
    func plainTerminalCommand(
        host: String,
        projectPath: String,
        tmuxSessionName: String? = nil,
        usesHostTmuxPrefix: Bool = false,
        keepsTmuxSelection: Bool = false
    ) -> NativeCLICommand {
        sshCommand(
            host: host,
            remoteCommand: Self.remotePlainTerminalCommand(
                projectPath: projectPath,
                tmuxSessionName: tmuxSessionName,
                usesHostTmuxPrefix: usesHostTmuxPrefix,
                keepsTmuxSelection: keepsTmuxSelection,
                shellStartup: RemoteHostShellStartups.shared.startup(on: host)
            )
        )
    }

    /// The shell starts as a login shell, as a new SSH login's does, and without `JUSTSESSIONS`, which tells startup
    /// files that the app runs a command rather than you a shell. The tmux client is started in the login shell
    /// that sets it, as a CLI tab's is, so it finds `tmux` wherever the host's startup files put it; tmux passes that
    /// shell's environment on to the panes of a server it starts, so the pane's shell drops the variable again.
    static func remotePlainTerminalCommand(
        projectPath: String,
        tmuxSessionName: String? = nil,
        usesHostTmuxPrefix: Bool = false,
        keepsTmuxSelection: Bool = false,
        shellStartup: RemoteShellStartup = .interactive
    ) -> String {
        let directCommand = "cd \(ShellQuoting.quoted(projectPath)) && exec \"$SHELL\" -l"
        guard let tmuxSessionName else { return directCommand }
        let paneCommand =
            "cd \(ShellQuoting.quoted(projectPath)) && exec /usr/bin/env -u \(RemoteShellStartup.environmentVariable) \"$SHELL\" -l"
        let tmuxCommand = RemoteTmuxAttachScript.command(
            sessionName: tmuxSessionName,
            paneCommand: paneCommand,
            sessionOptions: RemoteTmuxSessionOptions.setOptionCommandsForPlainTerminal(
                usingHostPrefix: usesHostTmuxPrefix, keepsSelection: keepsTmuxSelection)
        )
        return shellStartup.command(
            running: "command -v tmux >/dev/null 2>&1 && \(tmuxCommand); \(paneCommand)",
            environment: terminalEnvironment
        )
    }
}
