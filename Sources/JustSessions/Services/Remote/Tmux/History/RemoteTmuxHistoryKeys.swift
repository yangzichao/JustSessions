import Foundation

/// Gives a tab on an SSH host the keys and mouse of `TmuxHistoryKeys` while it is scrolled up. The host's tmux has one
/// copy mode key table for all its sessions, so the tab's client looks its keys up in a table of its own. tmux goes back
/// to the usual table after every key, so each binding selects the tab's again. Scrolling or dragging with the mouse
/// selects it first; copy mode entered from the keyboard, or by Find, keeps the host's own keys.
///
/// tmux 3.4 and 3.5 drop a bracketed paste in copy mode without looking it up as a key, so the tab says first that one
/// is coming, with a burst of focus reports (`TerminalPasteAnnouncement`), and the focus hooks leave copy mode. The
/// burst has a count of its own, as it may arrive in parts, between which `Any` takes reports off the unread ones.
enum RemoteTmuxHistoryKeys {
    static let keyTable = "justsessions-history"

    /// What the host's tmux reads as the tab attaches.
    static let configuration = (bindings + hooks + [commandAfterAttaching]).joined(separator: "\n")

    /// A client may attach to a pane still scrolled up.
    static let commandAfterAttaching = "if-shell -F '#{\(wasScrolledByMouse)}' '\(useTheTabsKeys)'"

    private static let bindings =
        TmuxHistoryKeys.keyboardAndMouseBindings.map { binding in
            bindKey(binding.key, command: binding.command, outsideTheHistory: binding.isMouse ? passOnMouse : passOnKey)
        } + [
            bindKey(
                "Any", command: TmuxHistoryKeys.anyOtherKeyCommand,
                outsideTheHistory: "if-shell -F '\(TmuxHistoryKeys.isKeyboardInput)' { \(passOnKey) } { \(passOnMouse) }")
        ]

    /// `copy-mode -H` is a double-click's at the bottom, which leaves again by itself.
    private static let hooks =
        [
            "set-hook after-copy-mode { if-shell -F '#{&&:#{mouse_x},#{!=:#{hook_flag_H},1}}'"
                + " { set-option -p \(wasScrolledByMouse) 1 ; \(useTheTabsKeys) } }"
        ]
        + ["client-focus-in", "client-focus-out"].map { hook in
            "set-hook \(hook) { if-shell -F '\(isTheTabsHistory)'"
                + " { \(TmuxHistoryKeys.countFocusReport) ; \(TmuxHistoryKeys.count(focusReportsInARow, forSeconds: 0.5))"
                + " ; if-shell -F '\(announcesPaste)' { set-option -pu \(focusReportsInARow) ; copy-mode -q } } }"
        }

    private static let wasScrolledByMouse = "@justsessions-scrolled-by-mouse"
    private static let isTheTabsHistory = "#{&&:#{pane_in_mode},#{\(wasScrolledByMouse)}}"
    private static let focusReportsInARow = "@justsessions-focus-reports-in-a-row"
    private static let announcesPaste = "#{==:#{\(focusReportsInARow)},\(TerminalPasteAnnouncement.focusReportCount)}"
    private static let useTheTabsKeys = "switch-client -T \(keyTable)"
    private static let passOnKey = "send-keys"
    private static let passOnMouse = "select-pane ; send-keys -M"

    private static func bindKey(_ key: String, command: String, outsideTheHistory: String) -> String {
        "bind-key -T \(keyTable) \(key) { if-shell -F '#{pane_in_mode}' { \(command) } { \(outsideTheHistory) }"
            + " ; if-shell -F '#{pane_in_mode}' { \(useTheTabsKeys) } { set-option -pu \(wasScrolledByMouse) } }"
    }
}
