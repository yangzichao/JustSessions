import AppKit

/// `CSI codepoint ; modifiers u`, which tmux passes on to a CLI that asks for modifyOtherKeys and turns into the key's
/// legacy byte for any other CLI where it has one.
enum CSIuKeySequence {
    static func sequence(codepoint: Int, modifiers: NSEvent.ModifierFlags) -> String {
        "\u{1B}[\(codepoint);\(XtermKeyModifiers.parameter(for: modifiers))u"
    }

    static func sequence(character: Character, modifiers: NSEvent.ModifierFlags) -> String {
        sequence(codepoint: character.unicodeScalars.first.map { Int($0.value) } ?? 0, modifiers: modifiers)
    }
}
