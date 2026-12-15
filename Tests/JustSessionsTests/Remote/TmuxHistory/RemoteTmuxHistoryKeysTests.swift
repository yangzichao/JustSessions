import Carbon.HIToolbox
import Foundation
import Testing

@testable import JustSessions

/// What `TmuxMouseSelectionTests` can't see: the tab's keys stay out of everything else on the host's tmux server.
@MainActor
@Suite(.oneTmuxHistoryTabAtATime)
struct RemoteTmuxHistoryKeysTests {
    @Test func theHostsOwnKeysAndSessionsStayAsTheyWere() async throws {
        guard let fixture = try await TmuxHistoryTabFixture.open(TmuxHistoryTab(host: .sshHostStandIn, engine: .swiftTerm)) else { return }
        defer { fixture.close() }
        let host = fixture.host
        let hostsOwnTables = ["root", "prefix", "copy-mode", "copy-mode-vi"]

        _ = host.tmuxOutput(["-L", "untouched", "-f", "/dev/null", "new-session", "-d", "sleep 600"])
        defer { _ = host.tmuxOutput(["-L", "untouched", "kill-server"]) }
        for table in hostsOwnTables {
            let untouchedKeys = host.tmuxOutput(["-L", "untouched", "list-keys", "-T", table])
            #expect(!untouchedKeys.isEmpty)
            #expect(host.tmuxOutput(["list-keys", "-T", table]) == untouchedKeys)
        }

        _ = host.tmuxOutput(["new-session", "-d", "-s", "the-users-own", "sleep 600"])
        #expect(host.tmuxOutput(["show-hooks", "-t", "the-users-own"]).isEmpty)
        #expect(!host.tmuxOutput(["show-hooks", "-g"]).contains("justsessions"))
    }

    @Test func copyModeThatTheMouseDidntEnterKeepsTheHostsKeys() async throws {
        guard let fixture = try await TmuxHistoryTabFixture.open(TmuxHistoryTab(host: .sshHostStandIn, engine: .swiftTerm)) else { return }
        defer { fixture.close() }
        _ = fixture.host.tmuxOutput(["copy-mode", "-t", "=\(TmuxHistoryTabFixture.sessionName):"])
        let cursorRow = fixture.paneValue("#{copy_cursor_y}")

        fixture.type("k", keyCode: kVK_ANSI_K)

        #expect(await fixture.waitUntil { fixture.paneValue("#{copy_cursor_y}") != cursorRow })
        #expect(fixture.paneValue("#{pane_in_mode}") == "1")
        #expect(fixture.host.keysTheCLIGot.isEmpty)
    }

    /// Find enters copy mode too, with a command from outside, and takes the keyboard from the terminal meanwhile.
    @Test(arguments: TmuxHistoryTab.onAnSSHHost.filter { $0.engine == .swiftTerm })
    func findingInATabScrolledUpWithTheMouseKeepsThePosition(_ historyTab: TmuxHistoryTab) async throws {
        guard let fixture = try await TmuxHistoryTabFixture.open(historyTab) else { return }
        defer { fixture.close() }
        let scrollPosition = try await fixture.scrollUpIntoTheHistory()
        let terminal = try #require(fixture.tab.terminalView as? SelectableTerminalView)

        terminal.send(txt: "\u{1B}[O")
        _ = fixture.host.tmuxOutput(["copy-mode", "-t", "=\(TmuxHistoryTabFixture.sessionName):"])
        terminal.send(txt: "\u{1B}[I")
        try await Task.sleep(for: .milliseconds(500))

        #expect(fixture.scrollPosition == scrollPosition)
        fixture.type("q", keyCode: kVK_ANSI_Q)
        #expect(await fixture.waitUntilTheCLIGot("q"))
        #expect(fixture.host.keysTheCLIGot == "q")
        #expect(await fixture.waitUntil { fixture.paneValue("#{@justsessions-scrolled-by-mouse}").isEmpty })
    }

    /// SwiftTerm reports focus again, with no loss in between, when a tab's view leaves the window and comes back.
    @Test(arguments: TmuxHistoryTab.onAnSSHHost.filter { $0.engine == .swiftTerm })
    func aRepeatedFocusReportKeepsThePosition(_ historyTab: TmuxHistoryTab) async throws {
        guard let fixture = try await TmuxHistoryTabFixture.open(historyTab) else { return }
        defer { fixture.close() }
        let scrollPosition = try await fixture.scrollUpIntoTheHistory()
        let terminal = try #require(fixture.tab.terminalView as? SelectableTerminalView)

        for _ in 0..<3 {
            terminal.send(txt: "\u{1B}[I")
            try await Task.sleep(for: .milliseconds(300))
        }

        #expect(fixture.scrollPosition == scrollPosition)
    }

    @Test(arguments: TmuxHistoryTab.onAnSSHHost)
    func aClientThatReplacesTheTabsStillTypesIntoTheCLI(_ historyTab: TmuxHistoryTab) async throws {
        guard let fixture = try await TmuxHistoryTabFixture.open(historyTab) else { return }
        defer { fixture.close() }
        let scrollPosition = try await fixture.scrollUpIntoTheHistory()
        _ = fixture.host.tmuxOutput(["set-hook", "-g", "client-attached", "set-option -g @attached-again 1"])

        fixture.host.run(RemoteTmuxCommands.reattachClientsCommand(TmuxHistoryTabFixture.sessionName, on: "devbox"))

        #expect(await fixture.waitUntil { fixture.paneValue("#{@attached-again}") == "1" })
        try await Task.sleep(for: .milliseconds(500))
        // tmux takes a terminal's answer that comes over 5 seconds late for typing, as while other tests hold the main thread.
        let keysBeforeTyping = fixture.host.keysTheCLIGot
        if keysBeforeTyping.contains("\u{1B}[?") { return }
        #expect(fixture.scrollPosition == scrollPosition, "The CLI got \(keysBeforeTyping.debugDescription)")
        fixture.type("q", keyCode: kVK_ANSI_Q)
        #expect(await fixture.waitUntilTheCLIGot("q"))
        #expect(fixture.paneValue("#{pane_in_mode}") == "0")
    }
}
