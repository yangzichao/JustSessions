import Foundation

/// tmux's side of **Copy on select**: off, text selected at the bottom stays selected until ⌘C, a click, or a key.
enum TmuxKeptSelection {
    static let option = "@justsessions-keeps-selection"

    static func optionValue(keepsSelection: Bool) -> String { keepsSelection ? "1" : "0" }

    /// ⌘C ends a selection at the bottom, where copy mode would go on hiding what the CLI prints.
    static func returnToTheBottomArguments(sessionName: String) -> [String] {
        let pane = "=\(sessionName):"
        return ["if-shell", "-F", "-t", pane, "#{==:#{scroll_position},0}", "send-keys -t '\(pane)' -X cancel"]
    }
}
