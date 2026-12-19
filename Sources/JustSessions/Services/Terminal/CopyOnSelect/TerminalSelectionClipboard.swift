import AppKit

/// tmux, and a CLI that takes the mouse, copy what is selected by themselves, by writing the terminal's clipboard
/// (OSC 52) as the mouse button goes up. With **Copy on select** off, that text waits here for ⌘C. A copy that follows
/// a key or a single click, such as Claude Code's `/copy`, was asked for and goes through.
@MainActor
final class TerminalSelectionClipboard {
    private(set) var textWaitingForCopy: String?
    var onCopyOfWaitingText: (() -> Void)?
    var pasteboard = NSPasteboard.general
    var copyOnSelectStore = TerminalCopyOnSelectStore.shared

    private var lastInputSelectedText = false

    func mouseWentDown(clickCount: Int) {
        textWaitingForCopy = nil
        lastInputSelectedText = clickCount > 1
    }

    func mouseDragged() {
        lastInputSelectedText = true
    }

    func typedOrPasted() {
        textWaitingForCopy = nil
        lastInputSelectedText = false
    }

    func keepsFromPasteboard(_ text: String) -> Bool {
        guard lastInputSelectedText, !copyOnSelectStore.copiesOnSelect else { return false }
        textWaitingForCopy = text.isEmpty ? nil : text
        return true
    }

    func copyWaitingText() -> Bool {
        guard let textWaitingForCopy else { return false }
        copy(textWaitingForCopy)
        onCopyOfWaitingText?()
        return true
    }

    func copy(_ text: String) {
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }
}
