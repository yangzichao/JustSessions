import AppKit
import Carbon.HIToolbox
import Foundation
import Testing

@testable import JustSessions

@MainActor
@Suite(.oneTmuxHistoryTabAtATime)
struct TmuxMouseSelectionTests {
    @Test(arguments: TmuxHistoryTab.all)
    func draggingOverTheHistoryCopiesAndStaysThere(_ historyTab: TmuxHistoryTab) async throws {
        guard let fixture = try await TmuxHistoryTabFixture.open(historyTab) else { return }
        defer { fixture.close() }
        let scrollPosition = try await fixture.scrollUpIntoTheHistory()

        try fixture.drag(fromX: 40, toX: 200)

        #expect(await fixture.waitUntil { fixture.copiedText.contains("alpha") })
        #expect(fixture.scrollPosition == scrollPosition)
        #expect(fixture.paneValue("#{selection_present}") == "1")

        try await Task.sleep(for: TmuxHistoryTabFixture.longerThanTmuxsDoubleClick)
        try fixture.click(count: 1, x: 90)

        #expect(await fixture.waitUntil { fixture.paneValue("#{selection_present}") == "0" })
        #expect(fixture.scrollPosition == scrollPosition)
    }

    @Test(arguments: TmuxHistoryTab.all, [(2, "alpha"), (3, "alpha beta gamma")])
    func clickingAWordOrLineOfTheHistoryCopiesItAndStaysThere(
        _ historyTab: TmuxHistoryTab, _ click: (count: Int, copies: String)
    ) async throws {
        guard let fixture = try await TmuxHistoryTabFixture.open(historyTab) else { return }
        defer { fixture.close() }
        let scrollPosition = try await fixture.scrollUpIntoTheHistory()

        try fixture.click(count: click.count, x: 90)

        #expect(await fixture.waitUntil { fixture.copiedText.contains(click.copies) })
        try await Task.sleep(for: .milliseconds(500))
        #expect(fixture.scrollPosition == scrollPosition)
    }

    @Test(arguments: TmuxHistoryTab.all)
    func draggingAtTheBottomCopiesAndGivesTheKeyboardBackToTheCLI(_ historyTab: TmuxHistoryTab) async throws {
        guard let fixture = try await TmuxHistoryTabFixture.open(historyTab) else { return }
        defer { fixture.close() }

        try fixture.drag(fromX: 40, toX: 200)

        #expect(await fixture.waitUntil { fixture.copiedText.contains("alpha") })
        #expect(await fixture.waitUntil { fixture.paneValue("#{pane_in_mode}") == "0" })
    }

    @Test(arguments: TmuxHistoryTab.all)
    func whatIsTypedOrPastedAfterSelectingReachesTheCLI(_ historyTab: TmuxHistoryTab) async throws {
        guard let fixture = try await TmuxHistoryTabFixture.open(historyTab) else { return }
        defer { fixture.close() }
        _ = try await fixture.scrollUpIntoTheHistory()
        try await fixture.copyByDragging()

        fixture.type("q", keyCode: kVK_ANSI_Q)

        #expect(await fixture.waitUntilTheCLIGot("q"))
        #expect(fixture.paneValue("#{pane_in_mode}") == "0")

        _ = try await fixture.scrollUpIntoTheHistory()
        try await fixture.copyByDragging()
        fixture.tab.terminalView.typeDroppedPaths(["/tmp/one", "/tmp/截图"])

        let keys = "q\u{1B}[200~/tmp/one \u{1B}[201~\u{1B}[200~/tmp/截图 \u{1B}[201~"
        #expect(await fixture.waitUntilTheCLIGot(keys))
        #expect(fixture.host.keysTheCLIGot == keys)
    }

    @Test(arguments: TmuxHistoryTab.all)
    func escWhileScrolledUpOnlyReturnsToTheBottom(_ historyTab: TmuxHistoryTab) async throws {
        guard let fixture = try await TmuxHistoryTabFixture.open(historyTab) else { return }
        defer { fixture.close() }
        _ = try await fixture.scrollUpIntoTheHistory()

        fixture.type("\u{1B}", keyCode: kVK_Escape)

        #expect(await fixture.waitUntil { fixture.paneValue("#{pane_in_mode}") == "0" })
        fixture.type("q", keyCode: kVK_ANSI_Q)
        #expect(await fixture.waitUntilTheCLIGot("q"))
        #expect(fixture.host.keysTheCLIGot == "q")
    }

    @Test(arguments: TmuxHistoryTab.all.filter { $0.engine == .swiftTerm })
    func theKeyboardLeavingAndReturningKeepsThePosition(_ historyTab: TmuxHistoryTab) async throws {
        guard let fixture = try await TmuxHistoryTabFixture.open(historyTab) else { return }
        defer { fixture.close() }
        let scrollPosition = try await fixture.scrollUpIntoTheHistory()
        let terminal = try #require(fixture.tab.terminalView as? SelectableTerminalView)
        let focusOut = "\u{1B}[O"
        let focusIn = "\u{1B}[I"

        terminal.send(txt: focusOut + focusIn)
        terminal.send(txt: focusOut)
        terminal.send(txt: focusIn)
        try await Task.sleep(for: .milliseconds(500))

        #expect(fixture.scrollPosition == scrollPosition)
        fixture.type("q", keyCode: kVK_ANSI_Q)
        #expect(await fixture.waitUntilTheCLIGot("q"))
        #expect(fixture.host.keysTheCLIGot == "q")
    }

    @Test(arguments: TmuxHistoryTab.all)
    func scrollingBackDownAfterSelectingShowsTheCLIsOutputAgain(_ historyTab: TmuxHistoryTab) async throws {
        guard let fixture = try await TmuxHistoryTabFixture.open(historyTab) else { return }
        defer { fixture.close() }
        _ = try await fixture.scrollUpIntoTheHistory()
        try fixture.drag(fromX: 40, toX: 200)

        try fixture.scroll(lines: -20)

        #expect(await fixture.waitUntil { fixture.paneValue("#{pane_in_mode}") == "0" })
        #expect(fixture.host.keysTheCLIGot.isEmpty)
    }
}
