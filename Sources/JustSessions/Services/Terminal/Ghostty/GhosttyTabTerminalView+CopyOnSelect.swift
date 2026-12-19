import GhosttyTerminal

/// `clipboard-write = ask` has Ghostty ask here before a program writes the clipboard. ⌘C doesn't ask.
extension GhosttyTabTerminalView: TerminalSurfaceClipboardConfirmationDelegate {
    func terminalDidRequestClipboardConfirmation(_ request: TerminalClipboardConfirmationRequest) {
        request.respond(allow: request.kind == .osc52Write && !selectionClipboard.keepsFromPasteboard(request.contents))
    }
}
