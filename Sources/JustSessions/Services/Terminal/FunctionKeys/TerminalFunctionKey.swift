import AppKit
import Carbon.HIToolbox

/// Keys that one of the engines sends in a form tmux doesn't read, or not at all, as the other engine sends them.
enum TerminalFunctionKey {
    /// Ghostty sends F3 with a modifier as `CSI 13 ; modifiers ~`, as kitty does, and tmux types its end into the CLI.
    case f3(NSEvent.ModifierFlags)
    /// Insert on a PC keyboard, which macOS calls Help. SwiftTerm sends nothing for it.
    case insert(NSEvent.ModifierFlags)
    /// tmux asks for the keypad's own codes, which SwiftTerm sends, and gives a CLI a line feed for this one.
    case keypadEnter
    /// Ghostty sends it to tmux 3.8 as `CSI 27 ; 2 ; 127 ~`, which a CLI gets with its Shift. Agents take it as Backspace.
    case backspaceWithShift

    init?(_ event: NSEvent) {
        guard event.type == .keyDown else { return nil }
        let modifiers = event.modifierFlags.intersection([.shift, .control, .option, .command])
        guard !modifiers.contains(.command) else { return nil }
        switch Int(event.keyCode) {
        case kVK_F3 where !modifiers.isEmpty: self = .f3(modifiers)
        case kVK_Help: self = .insert(modifiers)
        case kVK_ANSI_KeypadEnter where modifiers.isEmpty: self = .keypadEnter
        case kVK_Delete where modifiers == .shift: self = .backspaceWithShift
        default: return nil
        }
    }

    var bytesForTmux: String {
        switch self {
        case .f3(let modifiers): "\u{1B}[1;\(XtermKeyModifiers.parameter(for: modifiers))R"
        case .insert(let modifiers):
            modifiers.isEmpty ? "\u{1B}[2~" : "\u{1B}[2;\(XtermKeyModifiers.parameter(for: modifiers))~"
        case .keypadEnter: "\r"
        case .backspaceWithShift: "\u{7F}"
        }
    }
}
