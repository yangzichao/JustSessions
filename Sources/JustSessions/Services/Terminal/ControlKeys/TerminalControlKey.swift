import AppKit
import Carbon.HIToolbox

/// Ctrl-/, Ctrl-7, and Ctrl-_ all send 0x1f, which tmux names Ctrl-_ and re-encodes as `CSI 95;5u` for a CLI that asks
/// for modifyOtherKeys, such as Codex; SwiftTerm sends nothing for Ctrl-/ or Ctrl-Return at all, and Ctrl-A for
/// Ctrl-Shift-A; Ghostty sends nothing for Ctrl-Shift-A, Ctrl-I, or Ctrl-M. Other letters, Space, and Tab keep each
/// engine's own bytes, which tmux names correctly.
enum TerminalControlKey: Equatable {
    /// The character the key types, with Shift if it was pressed, as `?` for Ctrl-Shift-/.
    case punctuationOrDigit(Character)
    /// Control with `[`, `]`, or `\`, whose legacy bytes, Esc, GS, and FS, every terminal and tmux agree on.
    case bracketOrBackslash(Character)
    case underscore
    /// Control with I or M, whose legacy bytes are Tab and Return, as which CLIs read them.
    case letterTypingTabOrReturn(Character)
    case letterWithShift(Character)
    case spaceWithShift
    case returnKey(withShift: Bool)
    case backspace(withShift: Bool)
    case escape(withShift: Bool)

    init?(_ event: NSEvent) {
        guard event.type == .keyDown else { return nil }
        let modifiers = event.modifierFlags.intersection([.shift, .control, .option, .command])
        guard modifiers == .control || modifiers == [.control, .shift] else { return nil }
        let withShift = modifiers.contains(.shift)
        switch Int(event.keyCode) {
        case kVK_Return, kVK_ANSI_KeypadEnter:
            self = .returnKey(withShift: withShift)
        case kVK_Delete:
            self = .backspace(withShift: withShift)
        case kVK_Escape:
            self = .escape(withShift: withShift)
        case kVK_Space:
            guard withShift else { return nil }
            self = .spaceWithShift
        default:
            guard let character = PressedKeyCharacter.character(of: event) else { return nil }
            self.init(character, withShift: withShift)
        }
    }

    private init?(_ character: Character, withShift: Bool) {
        let lowercaseLetter = character.lowercased().first ?? character
        switch character {
        case "_": self = .underscore
        case _ where Self.lowercaseLetters.contains(lowercaseLetter):
            if withShift {
                self = .letterWithShift(lowercaseLetter)
            } else if lowercaseLetter == "i" || lowercaseLetter == "m" {
                self = .letterTypingTabOrReturn(lowercaseLetter)
            } else {
                return nil
            }
        case _ where Self.bracketsAndBackslash.contains(character): self = .bracketOrBackslash(character)
        case _ where character.isASCII: self = .punctuationOrDigit(character)
        default: return nil
        }
    }

    var bytesForTmux: String {
        switch self {
        case .punctuationOrDigit(let character): CSIuKeySequence.sequence(character: character, modifiers: .control)
        case .bracketOrBackslash(let character), .letterTypingTabOrReturn(let character):
            Self.legacyControlCharacter(for: character)
        case .underscore: "\u{1F}"
        case .letterWithShift(let letter): CSIuKeySequence.sequence(character: letter, modifiers: [.control, .shift])
        case .spaceWithShift: CSIuKeySequence.sequence(codepoint: 32, modifiers: [.control, .shift])
        case .returnKey(let withShift): CSIuKeySequence.sequence(codepoint: 13, modifiers: Self.controlModifiers(withShift))
        case .backspace(let withShift): CSIuKeySequence.sequence(codepoint: 127, modifiers: Self.controlModifiers(withShift))
        case .escape(let withShift): CSIuKeySequence.sequence(codepoint: 27, modifiers: Self.controlModifiers(withShift))
        }
    }

    /// What a terminal without tmux in between sends, as kitty and Ghostty do, for a SwiftTerm tab, which sends
    /// nothing for most of these.
    var legacyBytes: String? {
        switch self {
        case .punctuationOrDigit(let character): Self.legacyBytesForPunctuationAndDigits[character]
        case .bracketOrBackslash(let character), .letterTypingTabOrReturn(let character), .letterWithShift(let character):
            Self.legacyControlCharacter(for: character)
        case .underscore: "\u{1F}"
        case .spaceWithShift: "\u{00}"
        case .returnKey, .backspace, .escape: nil
        }
    }

    var isLetter: Bool {
        switch self {
        case .letterTypingTabOrReturn, .letterWithShift: true
        default: false
        }
    }

    static func legacyControlCharacter(for character: Character) -> String {
        String(UnicodeScalar((character.asciiValue ?? 0) & 0x1F))
    }

    static let lowercaseLetters = Set("abcdefghijklmnopqrstuvwxyz")
    private static let bracketsAndBackslash: Set<Character> = ["[", "]", "\\"]
    /// kitty's table, which Ghostty repeats, with Ctrl-- as Ctrl-_, as xterm and Terminal send it.
    private static let legacyBytesForPunctuationAndDigits: [Character: String] = [
        "/": "\u{1F}", "-": "\u{1F}", "2": "\u{00}", "3": "\u{1B}", "4": "\u{1C}", "5": "\u{1D}", "6": "\u{1E}", "7": "\u{1F}",
        "8": "\u{7F}", "@": "\u{00}", "^": "\u{1E}", "?": "\u{7F}",
    ]

    private static func controlModifiers(_ withShift: Bool) -> NSEvent.ModifierFlags {
        withShift ? [.control, .shift] : .control
    }
}
