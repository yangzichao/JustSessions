import AppKit

@testable import JustSessions

@MainActor
enum KeyCombinationPresses {
    /// A mouse movement comes right behind each key, as while the pointer moves over a CLI that follows it.
    private static let mouseMovement = "\u{1B}[<35;10;5M"

    static func pressAll(in tab: TerminalSession, windowNumber: Int) {
        tab.terminalView.sendThroughItsEngine(TmuxKeyCombinationReader.startOfKeys)
        for combination in KeyCombination.all {
            combination.press(in: tab.terminalView, windowNumber: windowNumber)
            tab.terminalView.sendThroughItsEngine(mouseMovement)
            tab.terminalView.sendThroughItsEngine(TmuxKeyCombinationReader.endOfKey)
        }
    }

    /// `tmux send-keys` with the key each press should arrive as, which tmux encodes for the CLI itself.
    static func tmuxSendKeysCommands(for engine: TerminalEngine, pane: String) -> [[String]] {
        let keys = KeyCombination.all.map { [$0.tmuxNameOfKeyTheCLIReceives(engine)] + ["{", "\\;", "}"] }
        let parts =
            [[[TmuxKeyCombinationReader.startOfKeys]]]
            + stride(from: 0, to: keys.count, by: keysInOneCommand).map { start in
                Array(keys[start..<min(start + keysInOneCommand, keys.count)])
            }
        return parts.map { ["send-keys", "-t", pane] + $0.joined() }
    }

    /// tmux takes up to 1,000 arguments.
    private static let keysInOneCommand = 200

    /// tmux 3.4 has no name for Control with most punctuation and types the one it is given. It passes those keys' CSI u
    /// on as it is.
    static func keysTmuxSent(_ keys: [String], for engine: TerminalEngine) -> [String] {
        zip(KeyCombination.all, keys).map { combination, key in
            let name = combination.tmuxNameOfKeyTheCLIReceives(engine)
            guard key.hasPrefix("C-"), key == name, let character = name.unicodeScalars.last else { return key }
            return "\u{1B}[\(character.value);\(name.hasPrefix("C-M-") ? 7 : 5)u"
        }
    }

    static func wrongKeys(received: [String], expected: [String]) -> [String] {
        KeyCombination.all.enumerated().compactMap { index, combination in
            let receivedKey = received.indices.contains(index) ? received[index] : nil
            let expectedKey = expected.indices.contains(index) ? expected[index] : nil
            guard receivedKey == nil || receivedKey != expectedKey else { return nil }
            return "\(combination): received\(readable(receivedKey)), expected\(readable(expectedKey))"
        }
    }

    private static func readable(_ key: String?) -> String {
        guard let key else { return " no more keys" }
        return key.isEmpty ? " nothing" : ControlKeyPress.readable(key)
    }
}

extension TabTerminalView {
    /// Takes its place behind keys that Ghostty hasn't sent yet, as the engine's own mouse and focus reports do.
    func sendThroughItsEngine(_ text: String) {
        if let ghosttyView = self as? GhosttyTabTerminalView { ghosttyView.sendAsTyped(text) }
        if let swiftTermView = self as? SelectableTerminalView { swiftTermView.send(txt: text) }
    }
}
