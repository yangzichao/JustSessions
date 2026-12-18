import AppKit

enum XtermKeyModifiers {
    /// One more than the sum of Shift 1, Option 2, and Control 4, as xterm's key sequences and CSI u write modifiers.
    static func parameter(for modifiers: NSEvent.ModifierFlags) -> Int {
        var parameter = 1
        if modifiers.contains(.shift) { parameter += 1 }
        if modifiers.contains(.option) { parameter += 2 }
        if modifiers.contains(.control) { parameter += 4 }
        return parameter
    }
}
