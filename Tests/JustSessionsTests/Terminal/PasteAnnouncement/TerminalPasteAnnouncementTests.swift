import Testing

@testable import JustSessions

struct TerminalPasteAnnouncementTests {
    private static let pasteStart = "\u{1B}[200~"
    private static let pasteEnd = "\u{1B}[201~"

    @Test(arguments: ["\u{1B}[I", "\u{1B}[O"])
    func aPasteFollowsABurstOfTheLastFocusReport(_ lastFocusReport: String) {
        var announcement = TerminalPasteAnnouncement()

        #expect(sent("\u{1B}[I", through: &announcement) == "\u{1B}[I")
        #expect(sent("\u{1B}[O", through: &announcement) == "\u{1B}[O")
        #expect(sent(lastFocusReport, through: &announcement) == lastFocusReport)

        let burst = String(repeating: lastFocusReport, count: 8)
        let wholePaste = Self.pasteStart + "截图" + Self.pasteEnd
        #expect(sent(wholePaste, through: &announcement) == burst + wholePaste)
        #expect(sent(Self.pasteStart, through: &announcement) == burst + Self.pasteStart)
        #expect(sent("text", through: &announcement) == "text")
        #expect(sent(Self.pasteEnd, through: &announcement) == Self.pasteEnd)
    }

    @Test func aTerminalThatNeverReportedItsFocusPastesAsItIs() {
        var announcement = TerminalPasteAnnouncement()

        #expect(sent("q", through: &announcement) == "q")
        #expect(sent(Self.pasteStart, through: &announcement) == Self.pasteStart)
    }

    private func sent(_ text: String, through announcement: inout TerminalPasteAnnouncement) -> String {
        String(decoding: announcement.announcingPaste(in: Array(text.utf8)), as: UTF8.self)
    }
}
