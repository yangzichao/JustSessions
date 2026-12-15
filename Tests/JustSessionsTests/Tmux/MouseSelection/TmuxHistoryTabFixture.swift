import AppKit
import Foundation
import Testing

@testable import JustSessions

/// A tab whose CLI in this Mac's tmux printed 200 lines and records the keys it gets, driven with mouse events on the
/// tab's terminal. `EDITOR` names vi, for which tmux would take its vi keys.
@MainActor
final class TmuxHistoryTabFixture {
    static let longerThanTmuxsDoubleClick = Duration.milliseconds(400)

    let sandbox: ThisMacTmuxSandbox
    let tab: TerminalSession
    private let window: NSWindow
    private let sessionName = "justsessions-claude-history"
    private let keyLog: URL

    static func open(engine: TerminalEngine) async throws -> TmuxHistoryTabFixture? {
        guard let sandbox = try ThisMacTmuxSandbox.make() else { return nil }
        let fixture = try TmuxHistoryTabFixture(sandbox: sandbox, engine: engine)
        fixture.tab.startIfNeeded()
        let isReady = await sandbox.waitUntil {
            screenText(of: fixture.tab.terminalView).contains("KEY_READER_READY") && fixture.paneValue("#{history_size}") != "0"
                && (fixture.tab.terminalView as? GhosttyTabTerminalView)?.terminalSurface?.isMouseCaptured != false
        }
        if !isReady { fixture.close() }
        try #require(isReady, "The tab never showed the CLI's output")
        // The tab would put what tmux copies on this Mac's clipboard.
        _ = sandbox.tmuxOutput(["set-option", "-s", "set-clipboard", "off"])
        return fixture
    }

    private init(sandbox: ThisMacTmuxSandbox, engine: TerminalEngine) throws {
        self.sandbox = sandbox
        keyLog = sandbox.root.appendingPathComponent("keys")
        let keyReader = try sandbox.writeExecutable(named: "key-reader", script: TmuxKeyboardReaderFixture.script)
        let cli = try sandbox.writeExecutable(
            named: "claude",
            script: """
                #!/bin/sh
                i=1; while [ $i -le 200 ]; do printf 'line %03d alpha beta gamma\\n' $i; i=$((i+1)); done
                printf '\\033[?2004h'
                exec "\(keyReader.path)"
                """)
        tab = TerminalSession(
            engine: engine,
            conversation: nil,
            provider: .claude,
            projectPath: sandbox.project.path,
            action: .new,
            displayTitle: "New claude session",
            command: sandbox.server.command(
                attachingTo: sessionName,
                running: sandbox.cliCommand(
                    cli,
                    extraEnvironment: [
                        "KEY_LOG": keyLog.path, "READY_MARKER": sandbox.root.appendingPathComponent("ready").path,
                        "KEY_BYTE_COUNT": "1000", "EDITOR": "vi",
                    ])
            ),
            tmuxSessionName: sessionName
        )
        _ = NSApplication.shared
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 900, height: 600), styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = tab.terminalView
        window.makeFirstResponder(tab.terminalView)
    }

    func close() {
        tab.close()
        window.close()
        sandbox.tearDown()
    }

    func paneValue(_ format: String) -> String {
        sandbox.tmuxOutput(["display-message", "-p", "-t", "=\(sessionName):", format]).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var copiedText: String { sandbox.tmuxOutput(["show-buffer"]) }

    var keysTheCLIGot: String { (try? String(contentsOf: keyLog, encoding: .utf8)) ?? "" }

    var scrollPosition: Int? { Int(paneValue("#{scroll_position}")) }

    func scrollUpIntoTheHistory() async throws -> Int {
        try scroll(lines: 5)
        try #require(await sandbox.waitUntil { (scrollPosition ?? 0) > 0 })
        var lastPosition = scrollPosition
        while true {
            try await Task.sleep(for: .milliseconds(200))
            if scrollPosition == lastPosition { break }
            lastPosition = scrollPosition
        }
        return try #require(lastPosition)
    }

    func waitUntilTheCLIGot(_ keys: String) async -> Bool {
        await sandbox.waitUntil { keysTheCLIGot.utf8.count >= keys.utf8.count }
    }

    func type(_ character: String, keyCode: Int) {
        tab.terminalView.keyDown(with: SyntheticKey.event(keyCode: keyCode, characters: character, window: window))
    }

    func scroll(lines: Int32) throws {
        let view = tab.terminalView
        view.mouseMoved(with: try mouseEvent(.mouseMoved, x: view.bounds.midX, y: view.bounds.midY))
        for _ in 0..<abs(lines) {
            let scroll = try #require(
                CGEvent(scrollWheelEvent2Source: nil, units: .line, wheelCount: 1, wheel1: lines.signum(), wheel2: 0, wheel3: 0))
            view.scrollWheel(with: try #require(NSEvent(cgEvent: scroll)))
        }
    }

    func drag(fromX startX: CGFloat, toX endX: CGFloat) throws {
        let view = tab.terminalView
        let middle = view.bounds.midY
        view.mouseMoved(with: try mouseEvent(.mouseMoved, x: startX, y: middle))
        view.mouseDown(with: try mouseEvent(.leftMouseDown, x: startX, y: middle))
        for step in 1...6 {
            let x = startX + (endX - startX) * CGFloat(step) / 6
            view.mouseDragged(with: try mouseEvent(.leftMouseDragged, x: x, y: middle))
        }
        view.mouseUp(with: try mouseEvent(.leftMouseUp, x: endX, y: middle))
    }

    func click(count: Int, x: CGFloat) throws {
        let view = tab.terminalView
        view.mouseMoved(with: try mouseEvent(.mouseMoved, x: x, y: view.bounds.midY))
        for clickNumber in 1...count {
            view.mouseDown(with: try mouseEvent(.leftMouseDown, x: x, y: view.bounds.midY, clickCount: clickNumber))
            view.mouseUp(with: try mouseEvent(.leftMouseUp, x: x, y: view.bounds.midY, clickCount: clickNumber))
        }
    }

    private func mouseEvent(_ type: NSEvent.EventType, x: CGFloat, y: CGFloat, clickCount: Int = 1) throws -> NSEvent {
        try #require(
            NSEvent.mouseEvent(
                with: type, location: tab.terminalView.convert(CGPoint(x: x, y: y), to: nil), modifierFlags: [],
                timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber, context: nil, eventNumber: 0,
                clickCount: type == .mouseMoved ? 0 : clickCount, pressure: type == .leftMouseUp ? 0 : 1))
    }
}
