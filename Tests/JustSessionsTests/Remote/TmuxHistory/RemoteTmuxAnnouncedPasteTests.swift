import Foundation
import Testing

@testable import JustSessions

/// How the bytes of `TerminalPasteAnnouncement` may reach the host's tmux: ssh and the host's terminal don't keep the
/// tab's writes apart, nor together.
@MainActor
@Suite(.oneTmuxHistoryTabAtATime)
struct RemoteTmuxAnnouncedPasteTests {
    private static let announcement = String(repeating: "\u{1B}[I", count: TerminalPasteAnnouncement.focusReportCount)
    private static let firstPaste = "\u{1B}[200~/tmp/one \u{1B}[201~"
    private static let secondPaste = "\u{1B}[200~/tmp/two \u{1B}[201~"

    @Test(arguments: TmuxHistoryTab.onAnSSHHost.filter { $0.engine == .swiftTerm })
    func anAnnouncementThatArrivesInTwoPartsLeavesTheHistory(_ historyTab: TmuxHistoryTab) async throws {
        guard let fixture = try await TmuxHistoryTabFixture.open(historyTab) else { return }
        defer { fixture.close() }
        let terminal = try #require(fixture.tab.terminalView as? SelectableTerminalView)
        _ = try await fixture.scrollUpIntoTheHistory()

        let leavesTheHistory = await fixture.waitUntil {
            terminal.send(txt: String(Self.announcement.prefix(9)))
            Thread.sleep(forTimeInterval: 0.02)
            terminal.send(txt: String(Self.announcement.dropFirst(9)))
            Thread.sleep(forTimeInterval: 0.2)
            return fixture.paneValue("#{pane_in_mode}") == "0"
        }

        #expect(leavesTheHistory)
        terminal.send(txt: Self.firstPaste)
        #expect(await fixture.waitUntilTheCLIGot(Self.firstPaste))
        #expect(fixture.host.keysTheCLIGot == Self.firstPaste)
    }

    @Test(arguments: TmuxHistoryTab.onAnSSHHost.filter { $0.engine == .swiftTerm })
    func anAnnouncementRightAfterAnotherLeavesTheHistoryAgain(_ historyTab: TmuxHistoryTab) async throws {
        guard let fixture = try await TmuxHistoryTabFixture.open(historyTab) else { return }
        defer { fixture.close() }
        let terminal = try #require(fixture.tab.terminalView as? SelectableTerminalView)

        for _ in 0..<2 {
            try fixture.scroll(lines: 5)
            #expect(await fixture.waitUntil { fixture.paneValue("#{pane_in_mode}") == "1" })
            terminal.send(txt: Self.announcement)
            #expect(await fixture.waitUntil { fixture.paneValue("#{pane_in_mode}") == "0" })
        }
    }

    @Test(arguments: TmuxHistoryTab.onAnSSHHost.filter { $0.engine == .swiftTerm })
    func twoPastesThatArriveTogetherBothReachTheCLI(_ historyTab: TmuxHistoryTab) async throws {
        guard let fixture = try await TmuxHistoryTabFixture.open(historyTab) else { return }
        defer { fixture.close() }
        let terminal = try #require(fixture.tab.terminalView as? SelectableTerminalView)
        _ = try await fixture.scrollUpIntoTheHistory()

        terminal.send(txt: Self.announcement + Self.firstPaste + Self.announcement + Self.secondPaste)

        let pastes = Self.firstPaste + Self.secondPaste
        #expect(await fixture.waitUntilTheCLIGot(pastes))
        #expect(fixture.host.keysTheCLIGot == pastes)
    }
}
