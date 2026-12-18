import AppKit
import Carbon.HIToolbox

/// A key with Option while Option is Meta. With an input method such as Pinyin, Ghostty sends the `。` that Option-.
/// types, and keypad Enter with Option as Return; SwiftTerm leaves Control and Shift out. Arrows, function keys, and
/// others that type nothing keep each engine's bytes.
struct TerminalOptionKey {
    private enum Key {
        case character(Character)
        /// Return, Tab, Esc, Space, or Backspace, by its own byte.
        case named(codepoint: UInt8)
    }

    /// tmux waits for the rest after these, and takes what comes right behind as part of it.
    private static let charactersStartingALongerSequenceAfterEsc: Set<Character> = ["[", "]", "O", "P"]

    private let key: Key
    private let modifiers: NSEvent.ModifierFlags

    init?(_ event: NSEvent) {
        guard event.type == .keyDown else { return nil }
        var modifiers = event.modifierFlags.intersection([.shift, .control, .option, .command])
        guard modifiers.contains(.option), !modifiers.contains(.command) else { return nil }
        switch Int(event.keyCode) {
        case kVK_Return, kVK_ANSI_KeypadEnter: key = .named(codepoint: 13)
        case kVK_Tab: key = .named(codepoint: 9)
        case kVK_Escape: key = .named(codepoint: 27)
        case kVK_Space, kVK_Delete:
            key = .named(codepoint: Int(event.keyCode) == kVK_Space ? 32 : 127)
            modifiers.remove(.shift)
        default:
            guard let character = PressedKeyCharacter.character(of: event) else { return nil }
            key = .character(character)
        }
        self.modifiers = modifiers
    }

    func bytes(cliRunsInTmux: Bool) -> String {
        switch key {
        case .named(let codepoint):
            guard cliRunsInTmux, modifiers != .option else { return "\u{1B}\(UnicodeScalar(codepoint))" }
            return CSIuKeySequence.sequence(codepoint: Int(codepoint), modifiers: modifiers)
        case .character(let character):
            if modifiers.contains(.control) { return bytesWithControl(character, cliRunsInTmux: cliRunsInTmux) }
            if cliRunsInTmux, Self.charactersStartingALongerSequenceAfterEsc.contains(character) {
                return CSIuKeySequence.sequence(character: character, modifiers: .option)
            }
            return "\u{1B}\(character)"
        }
    }

    /// Esc and the letter's control byte reads as Control-Option with that letter everywhere, except for I and M, whose
    /// control bytes are Tab and Return. CSI u writes a letter as its lowercase one, and Shift apart.
    private func bytesWithControl(_ character: Character, cliRunsInTmux: Bool) -> String {
        let letter = character.lowercased().first.flatMap { TerminalControlKey.lowercaseLetters.contains($0) ? $0 : nil }
        if cliRunsInTmux {
            guard let letter else {
                return CSIuKeySequence.sequence(character: character, modifiers: modifiers.subtracting(.shift))
            }
            if modifiers.contains(.shift) || letter == "i" || letter == "m" {
                return CSIuKeySequence.sequence(character: letter, modifiers: modifiers)
            }
        }
        let typesAControlCharacter = letter != nil || "[]\\_^@".contains(character)
        return "\u{1B}" + (typesAControlCharacter ? TerminalControlKey.legacyControlCharacter(for: character) : String(character))
    }
}
