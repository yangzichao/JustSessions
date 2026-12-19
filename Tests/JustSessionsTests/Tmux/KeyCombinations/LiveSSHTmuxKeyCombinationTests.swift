import AppKit
import Testing

@testable import JustSessions

/// As `ThisMacTmuxKeyCombinationTests`, with an SSH host's tmux, which encodes the expected keys itself, as its version
/// does.
@MainActor
@Suite(.serialized)
struct LiveSSHTmuxKeyCombinationTests {
    @Test(
        .enabled(if: LiveSSHTmuxHost.host != nil, "Set JUSTSESSIONS_LIVE_SSH_HOST to an SSH host with tmux"),
        arguments: TerminalEngine.allCases, TmuxKeyCombinationReader.modifyOtherKeysModesAgentsAskFor)
    func everyKeyCombinationReachesACLIInTheHostsTmux(_ engine: TerminalEngine, modifyOtherKeys: Int) async throws {
        let host = try #require(LiveSSHTmuxHost.host)
        let folder = "/tmp/justsessions-live-keys-\(UUID().uuidString)"
        let pressedSessionName = "justsessions-claude-live-pressed-\(engine.rawValue)-\(modifyOtherKeys)"
        let expectedSessionName = "justsessions-claude-live-sent-by-tmux-\(engine.rawValue)-\(modifyOtherKeys)"
        try LiveSSHTmuxHost.ssh(host, "mkdir -p \(folder) && cat > \(folder)/reader.py", input: TmuxKeyCombinationReader.script)
        defer {
            let endSessions = [pressedSessionName, expectedSessionName].map { "tmux kill-session -t =\($0) 2>/dev/null" }
            _ = try? LiveSSHTmuxHost.ssh(host, (endSessions + ["rm -rf \(folder)"]).joined(separator: "; "))
        }
        func startReader(logging log: String) -> String {
            "KEY_LOG=\(folder)/\(log) MODIFY_OTHER_KEYS=\(modifyOtherKeys) python3 \(folder)/reader.py"
        }

        let tab = TerminalSession(
            engine: engine,
            conversation: nil,
            provider: .claude,
            projectPath: folder,
            action: .new,
            displayTitle: "New claude session",
            command: RemoteCLICommandBuilder().command(
                host: host,
                provider: .claude,
                projectPath: folder,
                arguments: [],
                tmuxSessionName: pressedSessionName,
                usesHostTmuxPrefix: false,
                keepsTmuxSelection: false,
                startCommand: startReader(logging: "pressed")
            ),
            host: .ssh(host),
            tmuxSessionName: pressedSessionName
        )
        _ = NSApplication.shared
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 900, height: 600), styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = tab.terminalView
        window.makeFirstResponder(tab.terminalView)
        defer {
            tab.close()
            window.close()
        }
        tab.startIfNeeded()
        try #require(
            await LiveSSHTmuxHost.waitUntil { screenText(of: tab.terminalView).contains(TmuxKeyCombinationReader.readyText) },
            "\(screenText(of: tab.terminalView))")

        let sendKeys = KeyCombinationPresses.tmuxSendKeysCommands(for: engine, pane: "=\(expectedSessionName):")
            .map { (["tmux"] + $0.map(ShellQuoting.quoted)).joined(separator: " ") }
        let startExpected =
            "tmux new-session -d -x 100 -y 30 -s \(expectedSessionName) \(ShellQuoting.quoted(startReader(logging: "expected")))"
        try LiveSSHTmuxHost.ssh(host, ([startExpected, "sleep 2"] + sendKeys).joined(separator: "\n"))
        let expectedKeys = KeyCombinationPresses.keysTmuxSent(await receivedKeys(host, "\(folder)/expected"), for: engine)
        try #require(expectedKeys.count == KeyCombination.all.count)

        KeyCombinationPresses.pressAll(in: tab, windowNumber: window.windowNumber)
        let pressedKeys = await receivedKeys(host, "\(folder)/pressed")

        let wrongKeys = KeyCombinationPresses.wrongKeys(received: pressedKeys, expected: expectedKeys)
        let tmuxVersion = (try? LiveSSHTmuxHost.ssh(host, "tmux -V")) ?? "unknown"
        #expect(
            wrongKeys.isEmpty,
            "\(tmuxVersion) on \(host), \(wrongKeys.count) of \(KeyCombination.all.count) keys:\n\(wrongKeys.joined(separator: "\n"))")
    }

    private func receivedKeys(_ host: String, _ log: String) async -> [String] {
        var keys: [String] = []
        _ = await LiveSSHTmuxHost.waitUntil {
            keys = TmuxKeyCombinationReader.keys(in: Data(((try? LiveSSHTmuxHost.ssh(host, "cat \(log)")) ?? "").utf8))
            return keys.count >= KeyCombination.all.count
        }
        return keys
    }
}
