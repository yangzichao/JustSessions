import AppKit
import Foundation
import Testing

@testable import JustSessions

/// A tab whose CLI in tmux printed 200 lines and records the keys it gets, driven with mouse events on the tab's
/// terminal.
@MainActor
final class TmuxHistoryTabFixture {
    static let longerThanTmuxsDoubleClick = Duration.milliseconds(400)
    static let sessionName = "justsessions-codex-history"

    let host: any TmuxHistoryTabHost
    let tab: TerminalSession
    private let window: NSWindow

    static func open(_ historyTab: TmuxHistoryTab, keepsSelection: Bool = false) async throws -> TmuxHistoryTabFixture? {
        let host: (any TmuxHistoryTabHost)? =
            switch historyTab.host {
            case .thisMac: try LocalTmuxHistoryTabHost.thisMac(sessionName: sessionName, keepsSelection: keepsSelection)
            case .sshHostStandIn: try LocalTmuxHistoryTabHost.sshHostStandIn(sessionName: sessionName, keepsSelection: keepsSelection)
            case .liveSSHHost:
                try LiveSSHTmuxHistoryTabHost(
                    host: #require(LiveSSHTmuxHost.host), sessionName: sessionName, keepsSelection: keepsSelection)
            }
        guard let host else { return nil }
        let fixture = TmuxHistoryTabFixture(host: host, engine: historyTab.engine)
        fixture.tab.startIfNeeded()
        let isReady = await fixture.waitUntil {
            screenText(of: fixture.tab.terminalView).contains("KEY_READER_READY") && fixture.paneValue("#{history_size}") != "0"
                && (fixture.tab.terminalView as? GhosttyTabTerminalView)?.terminalSurface?.isMouseCaptured != false
        }
        let terminalText = screenText(of: fixture.tab.terminalView)
        if !isReady { fixture.close() }
        try #require(isReady, "The tab never showed the CLI's output: \(terminalText)")
        // The tab would put what tmux copies on this Mac's clipboard.
        _ = host.tmuxOutput(["set-option", "-s", "set-clipboard", "off"])
        _ = host.tmuxOutput(["set-buffer", "nothing copied yet"])
        return fixture
    }

    private init(host: any TmuxHistoryTabHost, engine: TerminalEngine) {
        self.host = host
        tab = TerminalSession(
            engine: engine,
            conversation: nil,
            provider: TmuxHistoryCLI.provider,
            projectPath: host.projectPath,
            action: .new,
            displayTitle: "New session",
            command: host.tabCommand,
            host: host.sessionHost,
            tmuxSessionName: Self.sessionName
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
        host.tearDown()
    }

    func waitUntil(_ condition: () -> Bool) async -> Bool {
        let deadline = ContinuousClock.now + .seconds(120)
        while ContinuousClock.now < deadline {
            if condition() { return true }
            try? await Task.sleep(for: .milliseconds(100))
        }
        return condition()
    }

    func paneValue(_ format: String) -> String {
        host.tmuxOutput(["display-message", "-p", "-t", "=\(Self.sessionName):", format]).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var copiedText: String { host.tmuxOutput(["show-buffer"]) }

    var scrollPosition: Int? { Int(paneValue("#{scroll_position}")) }

    func scrollUpIntoTheHistory() async throws -> Int {
        try scroll(lines: 5)
        try #require(await waitUntil { (scrollPosition ?? 0) > 0 })
        var lastPosition = scrollPosition
        while true {
            try await Task.sleep(for: .milliseconds(200))
            if scrollPosition == lastPosition { break }
            lastPosition = scrollPosition
        }
        return try #require(lastPosition)
    }

    func waitUntilTheCLIGot(_ keys: String) async -> Bool {
        await waitUntil { host.keysTheCLIGot.utf8.count >= keys.utf8.count }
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
        try dragWithoutLettingGo(fromX: startX, toX: endX)
        try letGo(atX: endX)
    }

    func dragWithoutLettingGo(fromX startX: CGFloat, toX endX: CGFloat) throws {
        let view = tab.terminalView
        let middle = view.bounds.midY
        view.mouseMoved(with: try mouseEvent(.mouseMoved, x: startX, y: middle))
        view.mouseDown(with: try mouseEvent(.leftMouseDown, x: startX, y: middle))
        for step in 1...6 {
            let x = startX + (endX - startX) * CGFloat(step) / 6
            view.mouseDragged(with: try mouseEvent(.leftMouseDragged, x: x, y: middle))
        }
    }

    func letGo(atX x: CGFloat) throws {
        let view = tab.terminalView
        view.mouseUp(with: try mouseEvent(.leftMouseUp, x: x, y: view.bounds.midY))
    }

    /// tmux 3.4 and 3.5 take a key that comes within a millisecond of the last mouse event for a paste, so what is typed
    /// next waits for the copy, as a person's typing does.
    func copyByDragging() async throws {
        _ = host.tmuxOutput(["set-buffer", "nothing copied yet"])
        try drag(fromX: 40, toX: 200)
        try #require(await waitUntil { copiedText.contains("alpha") })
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
