import Foundation

/// This Mac's tmux server is the app's own, so `TmuxHistoryKeys` replaces its copy mode keys.
enum ThisMacTmuxHistoryKeys {
    static let keyTable = "copy-mode"

    static let bindings: [(key: String, command: String)] =
        TmuxHistoryKeys.keyboardAndMouseBindings.map { ($0.key, $0.command) } + [("Any", TmuxHistoryKeys.anyOtherKeyCommand)]

    static let focusReportHooks: [(name: String, command: String)] = ["client-focus-in", "client-focus-out"].map {
        ($0, "if-shell -F '#{pane_in_mode}' { \(TmuxHistoryKeys.countFocusReport) }")
    }
}
