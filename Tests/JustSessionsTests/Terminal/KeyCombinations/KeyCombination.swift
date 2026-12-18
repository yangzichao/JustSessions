import AppKit
import Carbon.HIToolbox

@testable import JustSessions

/// A key pressed with any of Shift, Option, and Control, and the key a CLI in tmux should receive for it.
struct KeyCombination: Hashable {
    let key: KeyboardKey
    private let modifierFlags: NSEvent.ModifierFlags.RawValue

    init(_ key: KeyboardKey, _ modifiers: NSEvent.ModifierFlags = []) {
        self.key = key
        modifierFlags = modifiers.rawValue
    }

    var modifiers: NSEvent.ModifierFlags { NSEvent.ModifierFlags(rawValue: modifierFlags) }

    /// Every combination that is the CLI's. Ctrl-Tab and Ctrl-Shift-Tab change the app's tab (TAB-40). Characters typed
    /// alone or with Shift, and Shift-Space, belong to the input method. tmux has no bytes for Tab with Shift and
    /// Option for a CLI that asks for modifyOtherKeys 1.
    static let all: [KeyCombination] = {
        let modifierSets: [NSEvent.ModifierFlags] = [
            [], .shift, .control, .option, [.control, .shift], [.option, .shift], [.control, .option], [.control, .option, .shift],
        ]
        return modifierSets.flatMap { modifiers -> [KeyCombination] in
            let typesText = modifiers.isDisjoint(with: [.control, .option])
            let characterKeys = typesText ? [] : KeyboardKey.letters + KeyboardKey.digitsAndPunctuation
            let keypadKeys = modifiers.contains(.shift) ? [] : KeyboardKey.keypadCharacters
            return (characterKeys + keypadKeys + KeyboardKey.named).map { KeyCombination($0, modifiers) }
        }.filter { combination in
            switch combination.key {
            case .tab: combination.modifiers != .control && (combination.modifiers == .shift || !combination.modifiers.contains(.shift))
            case .space: combination.modifiers != .shift
            default: true
            }
        }
    }()

    /// tmux's name for the key the CLI should receive: the one pressed, but for a few that stand for another key.
    func tmuxNameOfKeyTheCLIReceives(_ engine: TerminalEngine) -> String {
        let withoutShift = modifiers.subtracting(.shift)
        switch (key, modifiers) {
        case (_, .control) where key.kind == .letter && key.name == "i": return "Tab"
        case (_, .control) where key.kind == .letter && key.name == "m": return "Enter"
        case (_, .control) where key.kind == .digitOrPunctuation && key.name == "[": return "Escape"
        case (_, [.option, .shift]) where key.kind == .letter: return "M-S-\(key.name.uppercased())"
        case (.left, .option): return "M-b"
        case (.right, .option): return "M-f"
        case (.backspace, .shift): return "BSpace"
        case (.backspace, _) where modifiers.contains([.option, .shift]): return Self.tmuxName(key, withoutShift)
        case (.space, _) where modifiers.contains([.option, .shift]): return Self.tmuxName(key, withoutShift)
        case (.escape, .shift) where engine == .swiftTerm: return "Escape"
        case (.pageUp, .shift) where engine == .ghostty, (.pageDown, .shift) where engine == .ghostty: return key.name
        default: return Self.tmuxName(key, modifiers)
        }
    }

    /// tmux writes a character with Shift as the shifted character, except for a letter with Control.
    private static func tmuxName(_ key: KeyboardKey, _ modifiers: NSEvent.ModifierFlags) -> String {
        var name = key.name
        var modifiers = modifiers
        switch key.kind {
        case .letter where modifiers.contains(.shift) && !modifiers.contains(.control),
            .digitOrPunctuation where modifiers.contains(.shift):
            name = USKeyboardLayout.characters(typedBy: key.keyCode, modifiers: .shift)
            modifiers.remove(.shift)
        case .named where key == .tab && modifiers.contains(.shift):
            name = "BTab"
            modifiers.remove(.shift)
        default: break
        }
        // A semicolon ends a tmux command.
        if name == ";" { name = "\\;" }
        return (modifiers.contains(.control) ? "C-" : "") + (modifiers.contains(.option) ? "M-" : "")
            + (modifiers.contains(.shift) ? "S-" : "") + name
    }

    /// As AppKit delivers a key: one with Control to `performKeyEquivalent` first, then to `keyDown` unless a view took it.
    @MainActor
    func press(in view: NSView, windowNumber: Int) {
        let event = event(windowNumber: windowNumber)
        if modifiers.contains(.control), view.performKeyEquivalent(with: event) { return }
        view.keyDown(with: event)
    }

    @MainActor
    func pressInTheBackground(in view: NSView, windowNumber: Int) {
        view.keyDown(with: event(windowNumber: windowNumber))
    }

    private func event(windowNumber: Int) -> NSEvent {
        let (characters, charactersIgnoringModifiers) = eventCharacters
        return NSEvent.keyEvent(
            with: .keyDown,
            location: .zero,
            modifierFlags: modifiers.union(NSEvent.ModifierFlags(rawValue: key.eventFlags)),
            timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: windowNumber,
            context: nil,
            characters: characters,
            charactersIgnoringModifiers: charactersIgnoringModifiers,
            isARepeat: false,
            keyCode: UInt16(key.keyCode)
        )!
    }

    private var eventCharacters: (characters: String, ignoringModifiers: String) {
        switch key.kind {
        case .letter, .digitOrPunctuation:
            return (
                USKeyboardLayout.characters(typedBy: key.keyCode, modifiers: modifiers),
                USKeyboardLayout.characters(typedBy: key.keyCode, modifiers: modifiers.intersection(.shift))
            )
        case .keypadCharacter, .named:
            let character = String(UnicodeScalar(UInt32(key.eventCharacter))!)
            if key == .tab, modifiers.contains(.shift) { return ("\u{19}", "\u{19}") }
            if key == .space, modifiers.contains(.control) { return ("\u{00}", character) }
            if key == .space, modifiers.contains(.option) { return ("\u{A0}", character) }
            return (character, character)
        }
    }
}

extension KeyCombination: CustomStringConvertible {
    var description: String {
        (modifiers.contains(.control) ? "Ctrl-" : "") + (modifiers.contains(.option) ? "Option-" : "")
            + (modifiers.contains(.shift) ? "Shift-" : "") + (key.kind == .keypadCharacter || key == .keypadEnter ? "Keypad" : "")
            + key.name
    }
}
