import AppKit
import Carbon.HIToolbox
import Testing

@testable import JustSessions

/// What **Copy on select** off does to a tab whose CLI runs in tmux. The tab's copies go to the test's own pasteboard.
@MainActor
@Suite(.oneTmuxHistoryTabAtATime)
struct TmuxKeptSelectionTests {
    @Test(arguments: TmuxHistoryTab.all)
    func textDraggedOverAtTheBottomStaysSelectedUntilItIsCopied(_ historyTab: TmuxHistoryTab) async throws {
        guard let tab = try await TabKeepingItsSelection.open(historyTab) else { return }
        defer { tab.close() }

        try await tab.selectByDragging()
        try await Task.sleep(for: .milliseconds(500))

        #expect(tab.fixture.paneValue("#{pane_in_mode} #{selection_present}") == "1 1")
        #expect(tab.clipboard.copiedText == "copied before")

        tab.fixture.tab.terminalView.copy(tab.fixture.tab.terminalView)

        #expect(tab.clipboard.copiedText?.contains("alpha") == true)
        #expect(await tab.fixture.waitUntil { tab.fixture.paneValue("#{pane_in_mode}") == "0" })
    }

    @Test(arguments: TmuxHistoryTab.all)
    func aClickOrTypingAtTheBottomDropsTheSelection(_ historyTab: TmuxHistoryTab) async throws {
        guard let tab = try await TabKeepingItsSelection.open(historyTab) else { return }
        defer { tab.close() }
        try await tab.selectByDragging()
        try await Task.sleep(for: TmuxHistoryTabFixture.longerThanTmuxsDoubleClick)

        try tab.fixture.click(count: 1, x: 90)

        #expect(await tab.fixture.waitUntil { tab.fixture.paneValue("#{pane_in_mode}") == "0" })
        #expect(tab.selectionClipboard.textWaitingForCopy == nil)

        try await Task.sleep(for: TmuxHistoryTabFixture.longerThanTmuxsDoubleClick)
        try await tab.selectByDragging()
        tab.fixture.type("q", keyCode: kVK_ANSI_Q)

        #expect(await tab.fixture.waitUntilTheCLIGot("q"))
        #expect(tab.fixture.paneValue("#{pane_in_mode}") == "0")
        #expect(tab.selectionClipboard.textWaitingForCopy == nil)
        #expect(tab.clipboard.copiedText == "copied before")
    }

    /// At the bottom a host's tmux keeps its own double-click, which drops the selection as it copies.
    @Test(arguments: TmuxHistoryTab.all, [(2, "alpha"), (3, "alpha beta gamma")])
    func aWordOrLineClickedAtTheBottomWaitsForCopy(
        _ historyTab: TmuxHistoryTab, _ click: (count: Int, selects: String)
    ) async throws {
        guard let tab = try await TabKeepingItsSelection.open(historyTab) else { return }
        defer { tab.close() }

        try tab.fixture.click(count: click.count, x: 90)

        let waits = await tab.fixture.waitUntil { tab.selectionClipboard.textWaitingForCopy?.contains(click.selects) == true }
        #expect(
            waits,
            "\(String(describing: tab.selectionClipboard.textWaitingForCopy)) waits; tmux copied \(tab.fixture.copiedText.debugDescription)"
        )
        try await Task.sleep(for: .milliseconds(500))
        #expect(tab.fixture.paneValue("#{pane_in_mode}") == (historyTab.host == .thisMac ? "1" : "0"))
        #expect(tab.clipboard.copiedText == "copied before")
        tab.fixture.tab.terminalView.copy(tab.fixture.tab.terminalView)
        #expect(tab.clipboard.copiedText?.contains(click.selects) == true)
    }

    @Test(arguments: TmuxHistoryTab.all)
    func copyingFromTheHistoryKeepsThePosition(_ historyTab: TmuxHistoryTab) async throws {
        guard let tab = try await TabKeepingItsSelection.open(historyTab) else { return }
        defer { tab.close() }
        let scrollPosition = try await tab.fixture.scrollUpIntoTheHistory()
        try await tab.selectByDragging()

        tab.fixture.tab.terminalView.copy(tab.fixture.tab.terminalView)
        try await Task.sleep(for: .milliseconds(500))

        #expect(tab.clipboard.copiedText?.contains("alpha") == true)
        #expect(tab.fixture.scrollPosition == scrollPosition)
    }

    @Test(arguments: TmuxHistoryTab.all)
    func aRunningTabFollowsTheChoice(_ historyTab: TmuxHistoryTab) async throws {
        guard let tab = try await TabKeepingItsSelection.open(historyTab) else { return }
        defer { tab.close() }

        for keepsSelection in [false, true] {
            tab.setKeepsSelection(keepsSelection)
            try await tab.selectByDragging()
            try await Task.sleep(for: .milliseconds(500))
            #expect(tab.fixture.paneValue("#{pane_in_mode}") == (keepsSelection ? "1" : "0"))
        }
    }
}
