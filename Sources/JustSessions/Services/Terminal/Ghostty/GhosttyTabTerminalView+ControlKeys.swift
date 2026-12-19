import AppKit

/// See `TerminalControlKey`. Without tmux, Ghostty's own bytes stay, except for the letters it sends nothing for. This
/// runs before `AppTerminalView.performKeyEquivalent`, which hands Ctrl-/ to Ghostty as Ctrl-_. Ghostty sends Ctrl-2 as
/// Ctrl-Space's 0x00 and Ctrl-Backspace as Ctrl-H's 0x08, which tmux names as those keys. While an input method composes
/// text, the key belongs to it.
extension GhosttyTabTerminalView {
    func sendControlKey(_ event: NSEvent) -> Bool {
        guard window?.firstResponder === self, !hasMarkedText(), !outputModeScanner.hasKittyKeyboardFlags,
            let controlKey = TerminalControlKey(event), let bytes = bytesToSend(for: controlKey)
        else { return false }
        selectionClipboard.typedOrPasted()
        sendAsTyped(bytes)
        return true
    }

    private func bytesToSend(for controlKey: TerminalControlKey) -> String? {
        if cliRunsInTmux { return controlKey.bytesForTmux }
        return controlKey.isLetter ? controlKey.legacyBytes : nil
    }
}
