import AppKit
import Carbon.HIToolbox

struct KeyboardKey: Hashable {
    enum Kind: Hashable {
        case letter, digitOrPunctuation, keypadCharacter, named
    }

    /// The character the key types, or tmux's name for a key that types none.
    let name: String
    let keyCode: Int
    let kind: Kind
    /// What the key's event carries for a named or keypad key, which Shift, Option, and Control mostly leave alone.
    let eventCharacter: Int
    let eventFlags: NSEvent.ModifierFlags.RawValue

    static let letters: [KeyboardKey] = [
        ("a", kVK_ANSI_A), ("b", kVK_ANSI_B), ("c", kVK_ANSI_C), ("d", kVK_ANSI_D), ("e", kVK_ANSI_E), ("f", kVK_ANSI_F),
        ("g", kVK_ANSI_G), ("h", kVK_ANSI_H), ("i", kVK_ANSI_I), ("j", kVK_ANSI_J), ("k", kVK_ANSI_K), ("l", kVK_ANSI_L),
        ("m", kVK_ANSI_M), ("n", kVK_ANSI_N), ("o", kVK_ANSI_O), ("p", kVK_ANSI_P), ("q", kVK_ANSI_Q), ("r", kVK_ANSI_R),
        ("s", kVK_ANSI_S), ("t", kVK_ANSI_T), ("u", kVK_ANSI_U), ("v", kVK_ANSI_V), ("w", kVK_ANSI_W), ("x", kVK_ANSI_X),
        ("y", kVK_ANSI_Y), ("z", kVK_ANSI_Z),
    ].map { KeyboardKey(name: $0.0, keyCode: $0.1, kind: .letter) }

    static let digitsAndPunctuation: [KeyboardKey] = [
        ("0", kVK_ANSI_0), ("1", kVK_ANSI_1), ("2", kVK_ANSI_2), ("3", kVK_ANSI_3), ("4", kVK_ANSI_4), ("5", kVK_ANSI_5),
        ("6", kVK_ANSI_6), ("7", kVK_ANSI_7), ("8", kVK_ANSI_8), ("9", kVK_ANSI_9), ("/", kVK_ANSI_Slash), ("-", kVK_ANSI_Minus),
        ("=", kVK_ANSI_Equal), (".", kVK_ANSI_Period), (",", kVK_ANSI_Comma), (";", kVK_ANSI_Semicolon), ("'", kVK_ANSI_Quote),
        ("`", kVK_ANSI_Grave), ("[", kVK_ANSI_LeftBracket), ("]", kVK_ANSI_RightBracket), ("\\", kVK_ANSI_Backslash),
    ].map { KeyboardKey(name: $0.0, keyCode: $0.1, kind: .digitOrPunctuation) }

    static let keypadCharacters: [KeyboardKey] = [
        ("0", kVK_ANSI_Keypad0), ("5", kVK_ANSI_Keypad5), ("9", kVK_ANSI_Keypad9), (".", kVK_ANSI_KeypadDecimal),
        ("+", kVK_ANSI_KeypadPlus), ("-", kVK_ANSI_KeypadMinus), ("*", kVK_ANSI_KeypadMultiply), ("/", kVK_ANSI_KeypadDivide),
    ].map {
        KeyboardKey(
            name: $0.0, keyCode: $0.1, kind: .keypadCharacter, eventCharacter: Int($0.0.unicodeScalars.first!.value),
            eventFlags: .numericPad)
    }

    static let returnKey = KeyboardKey(name: "Enter", keyCode: kVK_Return, kind: .named, eventCharacter: 13)
    static let keypadEnter = KeyboardKey(
        name: "Enter", keyCode: kVK_ANSI_KeypadEnter, kind: .named, eventCharacter: NSEnterCharacter, eventFlags: .numericPad)
    static let tab = KeyboardKey(name: "Tab", keyCode: kVK_Tab, kind: .named, eventCharacter: NSTabCharacter)
    static let space = KeyboardKey(name: "Space", keyCode: kVK_Space, kind: .named, eventCharacter: 32)
    static let backspace = KeyboardKey(name: "BSpace", keyCode: kVK_Delete, kind: .named, eventCharacter: NSDeleteCharacter)
    static let escape = KeyboardKey(name: "Escape", keyCode: kVK_Escape, kind: .named, eventCharacter: 27)
    static let left = KeyboardKey(
        name: "Left", keyCode: kVK_LeftArrow, kind: .named, eventCharacter: NSLeftArrowFunctionKey, eventFlags: [.function, .numericPad])
    static let right = KeyboardKey(
        name: "Right", keyCode: kVK_RightArrow, kind: .named, eventCharacter: NSRightArrowFunctionKey, eventFlags: [.function, .numericPad])
    static let pageUp = KeyboardKey(
        name: "PPage", keyCode: kVK_PageUp, kind: .named, eventCharacter: NSPageUpFunctionKey, eventFlags: .function)
    static let pageDown = KeyboardKey(
        name: "NPage", keyCode: kVK_PageDown, kind: .named, eventCharacter: NSPageDownFunctionKey, eventFlags: .function)

    static let named: [KeyboardKey] =
        [returnKey, keypadEnter, tab, space, backspace, escape, left, right, pageUp, pageDown]
        + [
            ("Up", kVK_UpArrow, NSUpArrowFunctionKey), ("Down", kVK_DownArrow, NSDownArrowFunctionKey),
        ].map { KeyboardKey(name: $0.0, keyCode: $0.1, kind: .named, eventCharacter: $0.2, eventFlags: [.function, .numericPad]) }
        + [
            ("Home", kVK_Home, NSHomeFunctionKey), ("End", kVK_End, NSEndFunctionKey), ("DC", kVK_ForwardDelete, NSDeleteFunctionKey),
            ("IC", kVK_Help, NSHelpFunctionKey), ("F1", kVK_F1, NSF1FunctionKey), ("F2", kVK_F2, NSF2FunctionKey),
            ("F3", kVK_F3, NSF3FunctionKey), ("F4", kVK_F4, NSF4FunctionKey), ("F5", kVK_F5, NSF5FunctionKey),
            ("F6", kVK_F6, NSF6FunctionKey), ("F7", kVK_F7, NSF7FunctionKey), ("F8", kVK_F8, NSF8FunctionKey),
            ("F9", kVK_F9, NSF9FunctionKey), ("F10", kVK_F10, NSF10FunctionKey), ("F11", kVK_F11, NSF11FunctionKey),
            ("F12", kVK_F12, NSF12FunctionKey),
        ].map { KeyboardKey(name: $0.0, keyCode: $0.1, kind: .named, eventCharacter: $0.2, eventFlags: .function) }

    private init(
        name: String, keyCode: Int, kind: Kind, eventCharacter: Int = 0, eventFlags: NSEvent.ModifierFlags = []
    ) {
        self.name = name
        self.keyCode = keyCode
        self.kind = kind
        self.eventCharacter = eventCharacter
        self.eventFlags = eventFlags.rawValue
    }
}
