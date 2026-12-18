import AppKit

enum PressedKeyCharacter {
    /// The character the key types alone or with Shift. An input method such as Pinyin types full-width punctuation,
    /// `【` for `[`, so for those the key's character on a US keyboard stands in. Nil for keys that type none.
    static func character(of event: NSEvent) -> Character? {
        guard let typed = event.charactersIgnoringModifiers, !typed.isEmpty else { return nil }
        if typed.unicodeScalars.allSatisfy(USKeyboardPunctuation.isInputMethodPunctuation) {
            return USKeyboardPunctuation.character(
                atKeyCode: Int(event.keyCode), withShift: event.modifierFlags.contains(.shift))
        }
        guard typed.unicodeScalars.count == 1, let scalar = typed.unicodeScalars.first,
            !CharacterSet.controlCharacters.contains(scalar), scalar.properties.generalCategory != .privateUse
        else { return nil }
        return Character(scalar)
    }
}
