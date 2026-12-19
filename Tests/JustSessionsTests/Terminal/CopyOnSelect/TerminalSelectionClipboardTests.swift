import Testing

@testable import JustSessions

@MainActor
struct TerminalSelectionClipboardTests {
    @Test func selectedTextWaitsForCopyWhileCopyOnSelectIsOff() throws {
        try withClipboard(copiesOnSelect: false) { clipboard, fixture in
            var copiesOfWaitingText = 0
            clipboard.onCopyOfWaitingText = { copiesOfWaitingText += 1 }
            clipboard.mouseWentDown(clickCount: 1)
            clipboard.mouseDragged()

            #expect(clipboard.keepsFromPasteboard("alpha"))
            #expect(fixture.copiedText == "copied before")
            #expect(copiesOfWaitingText == 0)

            #expect(clipboard.copyWaitingText())
            #expect(fixture.copiedText == "alpha")
            #expect(copiesOfWaitingText == 1)
        }
    }

    @Test(arguments: [2, 3])
    func aWordOrLinePickedByClicksWaitsToo(_ clickCount: Int) throws {
        try withClipboard(copiesOnSelect: false) { clipboard, _ in
            clipboard.mouseWentDown(clickCount: clickCount)

            #expect(clipboard.keepsFromPasteboard("alpha"))
            #expect(clipboard.textWaitingForCopy == "alpha")
        }
    }

    @Test func selectedTextIsCopiedWhileCopyOnSelectIsOn() throws {
        try withClipboard(copiesOnSelect: true) { clipboard, _ in
            clipboard.mouseWentDown(clickCount: 1)
            clipboard.mouseDragged()

            #expect(!clipboard.keepsFromPasteboard("alpha"))
            #expect(!clipboard.copyWaitingText())
        }
    }

    @Test func aCopyAskedForWithAKeyOrAClickGoesThrough() throws {
        try withClipboard(copiesOnSelect: false) { clipboard, _ in
            #expect(!clipboard.keepsFromPasteboard("before any input"))

            clipboard.mouseWentDown(clickCount: 1)
            #expect(!clipboard.keepsFromPasteboard("from a Copy button"))

            clipboard.mouseDragged()
            clipboard.typedOrPasted()
            #expect(!clipboard.keepsFromPasteboard("from /copy"))
        }
    }

    @Test func aClickOrTypingDropsTheWaitingText() throws {
        try withClipboard(copiesOnSelect: false) { clipboard, _ in
            for dropIt in [{ clipboard.mouseWentDown(clickCount: 1) }, { clipboard.typedOrPasted() }] {
                clipboard.mouseDragged()
                #expect(clipboard.keepsFromPasteboard("alpha"))

                dropIt()

                #expect(clipboard.textWaitingForCopy == nil)
                #expect(!clipboard.copyWaitingText())
            }
        }
    }

    private func withClipboard(
        copiesOnSelect: Bool, _ body: (TerminalSelectionClipboard, CopyOnSelectFixture) throws -> Void
    ) throws {
        let fixture = try CopyOnSelectFixture(copiesOnSelect: copiesOnSelect)
        defer { fixture.tearDown() }
        let clipboard = TerminalSelectionClipboard()
        fixture.use(in: clipboard)
        try body(clipboard, fixture)
    }
}
