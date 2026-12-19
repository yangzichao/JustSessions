import SwiftTerm

extension SelectableTerminalView {
    /// `LocalProcessTerminalView.clipboardCopy` can't be overridden, so this takes SwiftTerm's place in handling OSC 52.
    func keepSelectedTextFromPasteboardWhileCopyOnSelectIsOff() {
        getTerminal().registerOscHandler(code: 52) { [weak self] bytes in
            guard let self, let sequence = TerminalClipboardSequence(bytes) else { return }
            switch sequence {
            case .read(let selectionName):
                guard let content = clipboardRead(source: self) else { return }
                getTerminal().sendResponse(text: "\u{1B}]52;\(selectionName);\(content.base64EncodedString())\u{1B}\\")
            case .write(let content):
                guard let text = String(data: content, encoding: .utf8), !selectionClipboard.keepsFromPasteboard(text) else { return }
                selectionClipboard.copy(text)
            }
        }
    }
}
