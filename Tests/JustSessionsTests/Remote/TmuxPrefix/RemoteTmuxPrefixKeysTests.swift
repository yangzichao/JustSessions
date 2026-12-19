import Foundation
import Testing

@testable import JustSessions

@Suite(.oneTmuxSandboxAtATime)
struct RemoteTmuxPrefixKeysTests {
    @Test func sessionHasNoPrefixKeysUntilTheHostUsesItsOwnAndEachAttachSetsTheChoiceAgain() throws {
        guard let tmuxDirectory = TmuxSandbox.installedTmuxDirectory else { return }
        let sandbox = try TmuxSandbox(tmuxDirectory: tmuxDirectory, tmuxConfiguration: "set -g prefix C-a\nset -g prefix2 C-q\n")
        defer { sandbox.tearDown() }
        let tmuxName = TmuxSessionName.unique(for: .claude)
        func tabCommand(usingHostPrefix: Bool) -> String {
            RemoteCLICommandBuilder.remoteCommand(
                provider: .claude,
                projectPath: sandbox.project.path,
                arguments: ["--resume", "abc"],
                tmuxSessionName: tmuxName,
                usesHostTmuxPrefix: usingHostPrefix,
                keepsTmuxSelection: false
            )
        }
        func prefixKeys(of sessionName: String) -> [String] {
            let target = ShellQuoting.quoted(sessionName)
            return sandbox.run("tmux show-options -Av -t \(target) prefix \\; show-options -Av -t \(target) prefix2")
                .split(whereSeparator: \.isNewline).map(String.init)
        }

        let firstClient = try sandbox.startClient(tabCommand(usingHostPrefix: false))
        #expect(sandbox.waitUntil { sandbox.launchCount == 1 })
        #expect(prefixKeys(of: tmuxName) == ["None", "None"])

        _ = sandbox.run(RemoteTmuxCommands.setPrefixOptionsCommand(usingHostPrefix: true, on: "devbox"))
        #expect(prefixKeys(of: tmuxName) == ["C-a", "C-q"])

        firstClient.terminate()
        firstClient.waitUntilExit()
        let secondClient = try sandbox.startClient(tabCommand(usingHostPrefix: true))
        Thread.sleep(forTimeInterval: 1.5)
        #expect(sandbox.launchCount == 1)
        #expect(prefixKeys(of: tmuxName) == ["C-a", "C-q"])

        _ = sandbox.run("tmux new-session -d -s mine 'sleep 600'")
        _ = sandbox.run(RemoteTmuxCommands.setPrefixOptionsCommand(usingHostPrefix: false, on: "devbox"))
        #expect(prefixKeys(of: tmuxName) == ["None", "None"])
        #expect(prefixKeys(of: "mine") == ["C-a", "C-q"])
        secondClient.terminate()
        secondClient.waitUntilExit()
    }
}
