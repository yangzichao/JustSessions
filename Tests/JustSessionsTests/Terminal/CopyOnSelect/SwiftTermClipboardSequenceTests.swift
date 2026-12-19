import AppKit
import Testing

@testable import JustSessions

@MainActor
struct SwiftTermClipboardSequenceTests {
    @Test(arguments: [true, false])
    func aProgramsCopyReachesThePasteboardUnlessItIsOfSelectedText(_ followsADrag: Bool) throws {
        let fixture = try CopyOnSelectFixture(copiesOnSelect: false)
        defer { fixture.tearDown() }
        let terminal = SelectableTerminalView(frame: NSRect(x: 0, y: 0, width: 400, height: 200))
        fixture.use(in: terminal.selectionClipboard)
        if followsADrag { terminal.selectionClipboard.mouseDragged() }

        terminal.feed(text: "\u{1B}]52;c;\(Data("截图 alpha".utf8).base64EncodedString())\u{07}")

        #expect(fixture.copiedText == (followsADrag ? "copied before" : "截图 alpha"))
        if followsADrag {
            terminal.copy(terminal)
            #expect(fixture.copiedText == "截图 alpha")
        }
    }

    @Test func theSequenceIsReadAsSwiftTermReadsIt() {
        #expect(TerminalClipboardSequence(Array(";YWxwaGE=".utf8)[...]) == .write(Data("alpha".utf8)))
        #expect(TerminalClipboardSequence(Array("p;?".utf8)[...]) == .read(selectionName: "p"))
        #expect(TerminalClipboardSequence(Array(";?".utf8)[...]) == .read(selectionName: "c"))
        #expect(TerminalClipboardSequence(Array("c".utf8)[...]) == nil)
        #expect(TerminalClipboardSequence(Array("c;not base64!".utf8)[...]) == nil)
    }
}
