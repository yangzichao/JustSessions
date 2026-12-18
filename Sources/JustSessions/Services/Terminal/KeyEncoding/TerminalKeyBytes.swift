import AppKit

/// The bytes a tab sends for a key itself, with either engine, because an engine sends it as another key, in a form
/// tmux doesn't read, or not at all. Nil leaves the key to the engine. Keys with Control are `TerminalControlKey`'s.
enum TerminalKeyBytes {
    static func bytes(for event: NSEvent, cliRunsInTmux: Bool, optionIsMeta: Bool) -> String? {
        if cliRunsInTmux {
            if ShiftReturnKey.matches(event) { return ShiftReturnKey.csiUSequence }
            if let functionKey = TerminalFunctionKey(event) { return functionKey.bytesForTmux }
        }
        guard optionIsMeta else { return nil }
        return TerminalOptionKey(event)?.bytes(cliRunsInTmux: cliRunsInTmux)
    }
}
