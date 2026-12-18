import AppKit
import Testing

@testable import JustSessions

/// Every key with every combination of Shift, Option, and Control reaches a CLI in this Mac's tmux as the key it is,
/// with either engine: with the bytes tmux itself sends for that key. Runs the installed tmux in a sandbox server; see
/// `ThisMacTmuxSandbox`.
@MainActor
struct ThisMacTmuxKeyCombinationTests {
    @Test(arguments: TerminalEngine.allCases, TmuxKeyCombinationReader.modifyOtherKeysModesAgentsAskFor)
    func everyKeyCombinationReachesTheCLI(_ engine: TerminalEngine, modifyOtherKeys: Int) async throws {
        guard let sandbox = try ThisMacTmuxSandbox.make() else { return }
        defer { sandbox.tearDown() }
        let expected = try await KeyReaderTab.open(in: sandbox, engine: engine, modifyOtherKeys: modifyOtherKeys, name: "sent-by-tmux")
        defer { expected.close() }
        for command in KeyCombinationPresses.tmuxSendKeysCommands(for: engine, pane: expected.tmuxSessionName) {
            _ = sandbox.tmuxOutput(command)
        }
        let expectedKeys = await expected.receivedKeys(count: KeyCombination.all.count)
        try #require(
            expectedKeys.count == KeyCombination.all.count,
            "tmux sent \(expectedKeys.count) of \(KeyCombination.all.count) keys, the last \(expectedKeys.suffix(3))")

        let pressed = try await KeyReaderTab.open(in: sandbox, engine: engine, modifyOtherKeys: modifyOtherKeys, name: "pressed")
        defer { pressed.close() }
        KeyCombinationPresses.pressAll(in: pressed.tab, windowNumber: pressed.window.windowNumber)
        let receivedKeys = await pressed.receivedKeys(count: KeyCombination.all.count)

        let wrongKeys = KeyCombinationPresses.wrongKeys(received: receivedKeys, expected: expectedKeys)
        #expect(wrongKeys.isEmpty, "\(wrongKeys.count) of \(KeyCombination.all.count) keys:\n\(wrongKeys.joined(separator: "\n"))")
    }
}

@MainActor
private struct KeyReaderTab {
    let tab: TerminalSession
    let window: NSWindow
    let tmuxSessionName: String
    private let sandbox: ThisMacTmuxSandbox
    private let keyLog: URL

    static func open(
        in sandbox: ThisMacTmuxSandbox, engine: TerminalEngine, modifyOtherKeys: Int, name: String
    ) async throws -> KeyReaderTab {
        let keyLog = sandbox.root.appendingPathComponent("keys-\(name)")
        let cli = try sandbox.writeExecutable(named: "claude", script: TmuxKeyCombinationReader.script)
        let environment = ["KEY_LOG": keyLog.path, "MODIFY_OTHER_KEYS": "\(modifyOtherKeys)"]
        let tmuxSessionName = "justsessions-claude-\(name)"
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
        tab.startIfNeeded()
        let readerTab = KeyReaderTab(tab: tab, window: window, tmuxSessionName: tmuxSessionName, sandbox: sandbox, keyLog: keyLog)
        let isReady = await sandbox.waitUntil { screenText(of: tab.terminalView).contains(TmuxKeyCombinationReader.readyText) }
        if !isReady { readerTab.close() }
        try #require(isReady, "\(sandbox.launchDiagnostics(for: tab))")
        return readerTab
    }

    func receivedKeys(count: Int) async -> [String] {
        let received = { TmuxKeyCombinationReader.keys(in: (try? Data(contentsOf: keyLog)) ?? Data()) }
        _ = await sandbox.waitUntil { received().count >= count }
        return received()
    }

    func close() {
        tab.close()
        window.close()
    }
}
