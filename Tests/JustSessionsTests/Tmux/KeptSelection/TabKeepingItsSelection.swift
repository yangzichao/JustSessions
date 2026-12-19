import Testing

@testable import JustSessions

/// A `TmuxHistoryTabFixture` opened with **Copy on select** off, whose terminal copies to the test's own pasteboard.
@MainActor
struct TabKeepingItsSelection {
    let fixture: TmuxHistoryTabFixture
    let clipboard: CopyOnSelectFixture

    var selectionClipboard: TerminalSelectionClipboard { fixture.tab.terminalView.selectionClipboard }

    static func open(_ historyTab: TmuxHistoryTab) async throws -> TabKeepingItsSelection? {
        guard let fixture = try await TmuxHistoryTabFixture.open(historyTab, keepsSelection: true) else { return nil }
        let tab = TabKeepingItsSelection(fixture: fixture, clipboard: try CopyOnSelectFixture(copiesOnSelect: false))
        tab.clipboard.use(in: tab.selectionClipboard)
        tab.selectionClipboard.onCopyOfWaitingText = {
            _ = fixture.host.tmuxOutput(
                TmuxKeptSelection.returnToTheBottomArguments(sessionName: TmuxHistoryTabFixture.sessionName))
        }
        // Nothing the tab copies reaches this Mac's clipboard, so its tmux may copy.
        _ = fixture.host.tmuxOutput(["set-option", "-s", "set-clipboard", "external"])
        return tab
    }

    /// tmux sends the terminal no copy made before it has drawn copy mode, so this drag lasts as long as a person's.
    func selectByDragging() async throws {
        try fixture.dragWithoutLettingGo(fromX: 40, toX: 200)
        try #require(await fixture.waitUntil { fixture.paneValue("#{selection_present}") == "1" })
        try await Task.sleep(for: .milliseconds(100))
        try fixture.letGo(atX: 200)
        try #require(await fixture.waitUntil { selectionClipboard.textWaitingForCopy?.contains("alpha") == true })
    }

    func setKeepsSelection(_ keepsSelection: Bool) {
        fixture.host.setKeepsSelection(keepsSelection)
    }

    func close() {
        fixture.close()
        clipboard.tearDown()
    }
}
