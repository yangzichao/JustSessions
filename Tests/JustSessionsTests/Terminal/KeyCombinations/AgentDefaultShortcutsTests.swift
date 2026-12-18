import AppKit
import Testing

@testable import JustSessions

struct AgentDefaultShortcutsTests {
    /// Ctrl-Tab and Ctrl-Shift-Tab change the app's tab (TAB-40), and Shift-Space belongs to the input method.
    private static let keysTheAppKeeps: Set<String> = ["ctrl+tab", "ctrl+shift+tab", "shift+space"]

    @Test(arguments: AgentDefaultShortcuts.all)
    func everyDefaultShortcutIsAmongTheKeysPressedInTheKeyCombinationTests(_ agent: AgentDefaultShortcuts) throws {
        let pressed = Set(KeyCombination.all)
        for shortcut in agent.keys where !Self.keysTheAppKeeps.contains(shortcut) {
            let combination = try #require(Self.combination(shortcut), "\(shortcut) names no key")
            #expect(pressed.contains(combination), "\(shortcut)")
        }
    }

    private static func combination(_ shortcut: String) -> KeyCombination? {
        let parts = shortcut.split(separator: "+", omittingEmptySubsequences: false).map(String.init)
        guard let keyName = parts.last else { return nil }
        var modifiers: NSEvent.ModifierFlags = []
        for modifier in parts.dropLast() {
            switch modifier {
            case "ctrl": modifiers.insert(.control)
            case "alt": modifiers.insert(.option)
            case "shift": modifiers.insert(.shift)
            default: return nil
            }
        }
        if keyName == "_" { return combination(parts.dropLast().joined(separator: "+") + "+shift+-") }
        let name = tmuxNames[keyName] ?? keyName
        let keys = KeyboardKey.letters + KeyboardKey.digitsAndPunctuation + KeyboardKey.named
        return keys.first { $0.name == name || $0.name == name.uppercased() }.map { KeyCombination($0, modifiers) }
    }

    private static let tmuxNames = [
        "escape": "Escape", "enter": "Enter", "tab": "Tab", "space": "Space", "backspace": "BSpace", "delete": "DC", "insert": "IC",
        "up": "Up", "down": "Down", "left": "Left", "right": "Right", "pageup": "PPage", "pagedown": "NPage", "home": "Home", "end": "End",
    ]
}
