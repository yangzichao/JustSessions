import AppKit

/// AppKit offers a key with Control to `performKeyEquivalent` before `keyDown`, but only to `keyDown` while the app is
/// in the background, as for a key another app posts to it. Once the program turns on the kitty keyboard protocol,
/// SwiftTerm encodes the key itself.
extension SelectableTerminalView {
    func sendControlKey(_ event: NSEvent) -> Bool {
        guard window?.firstResponder === self, !hasMarkedText(), let bytes = bytesToSend(forControlKey: event) else { return false }
        selectionClipboard.typedOrPasted()
        send(txt: bytes)
        return true
    }

    func bytesToSend(forControlKey event: NSEvent) -> String? {
        guard terminal.keyboardEnhancementFlags.isEmpty, let controlKey = TerminalControlKey(event) else { return nil }
        return cliRunsInTmux ? controlKey.bytesForTmux : controlKey.legacyBytes
    }
}
