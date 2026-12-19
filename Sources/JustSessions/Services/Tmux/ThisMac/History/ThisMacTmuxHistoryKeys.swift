import Foundation

/// This Mac's tmux server is the app's own, so `TmuxHistoryKeys` replaces its copy mode keys.
enum ThisMacTmuxHistoryKeys {
    static let keyTable = "copy-mode"

    static let bindings: [(key: String, command: String)] =
        TmuxHistoryKeys.keyboardAndMouseBindings.map { ($0.key, $0.command) } + [("Any", TmuxHistoryKeys.anyOtherKeyCommand)]

    /// tmux's own, but for `TmuxKeptSelection`. A host's tmux keeps its own, as all its sessions share them.
    static let bindingsAtTheBottom: [(key: String, command: String)] = [
        ("DoubleClick1Pane", selectingByClicksAtTheBottom("select-word")),
        ("TripleClick1Pane", selectingByClicksAtTheBottom("select-line")),
    ]

    /// tmux sends the terminal no copy made before it has drawn copy mode, which `run-shell -d 0` lets it do.
    private static func selectingByClicksAtTheBottom(_ selection: String) -> String {
        "select-pane -t = ; if-shell -F '#{||:#{pane_in_mode},#{mouse_any_flag}}' { send-keys -M }"
            + " { copy-mode -H ; run-shell -d 0 ; \(TmuxHistoryKeys.selectingByClicks(selection)) }"
    }

    static let focusReportHooks: [(name: String, command: String)] = ["client-focus-in", "client-focus-out"].map {
        ($0, "if-shell -F '#{pane_in_mode}' { \(TmuxHistoryKeys.countFocusReport) }")
    }
}
