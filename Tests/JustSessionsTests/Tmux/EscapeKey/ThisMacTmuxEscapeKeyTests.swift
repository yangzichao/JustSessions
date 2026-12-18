import AppKit
import Testing

@testable import JustSessions

/// Runs the installed tmux in a sandbox server; see `ThisMacTmuxSandbox`.
@MainActor
struct ThisMacTmuxEscapeKeyTests {
    @Test(arguments: TerminalEngine.allCases, [true, false])
    func escReachesTheCLIWhateverComesRightBehindIt(_ engine: TerminalEngine, cliAsksForModifyOtherKeys: Bool) async throws {
        guard let sandbox = try ThisMacTmuxSandbox.make() else { return }
        defer { sandbox.tearDown() }
        let expectedBytes = EscapeKeyWithInputRightBehind.bytesTheCLIReceives
        let keyLog = sandbox.root.appendingPathComponent("keys")
        let readyMarker = sandbox.root.appendingPathComponent("ready")
        let cli = try sandbox.writeExecutable(named: "claude", script: TmuxKeyboardReaderFixture.script)
        var environment = ["KEY_LOG": keyLog.path, "READY_MARKER": readyMarker.path, "KEY_BYTE_COUNT": "\(expectedBytes.utf8.count)"]
        if cliAsksForModifyOtherKeys { environment["ASKS_FOR_EXTENDED_KEYS"] = "1" }
        let tmuxSessionName = "justsessions-claude-escape-key"
        let tab = TerminalSession(
            engine: engine,
            conversation: nil,
            provider: .claude,
            projectPath: sandbox.project.path,
            action: .new,
            displayTitle: "New claude session",
            command: sandbox.server.command(attachingTo: tmuxSessionName, running: sandbox.cliCommand(cli, extraEnvironment: environment)),
            tmuxSessionName: tmuxSessionName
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
            await sandbox.waitUntil {
                FileManager.default.fileExists(atPath: readyMarker.path)
                    && sandbox.tmuxOutput(["list-clients", "-F", "#{session_name}"]) == "\(tmuxSessionName)\n"
                    && screenText(of: tab.terminalView).contains("KEY_READER_READY")
            }, "\(sandbox.launchDiagnostics(for: tab))")
        try await EscapeKeyWithInputRightBehind.press(in: tab, windowNumber: window.windowNumber)

        _ = await sandbox.waitUntil { ((try? Data(contentsOf: keyLog))?.count ?? 0) >= expectedBytes.utf8.count }
        let receivedBytes = String(decoding: (try? Data(contentsOf: keyLog)) ?? Data(), as: UTF8.self)
        #expect(
            receivedBytes == expectedBytes,
            "Received:\(ControlKeyPress.readable(receivedBytes))\nExpected:\(ControlKeyPress.readable(expectedBytes))"
        )
    }
}
