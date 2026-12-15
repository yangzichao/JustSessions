import Foundation

/// The keys and mouse of a pane scrolled up into its history, which tmux calls copy mode. tmux's own bindings leave copy
/// mode, and so jump to the bottom, once a drag or double-click has copied, and drop what is typed or pasted there.
enum ThisMacTmuxHistoryKeys {
    static let keyTable = "copy-mode"

    static let bindings: [(key: String, command: String)] = [
        ("MouseDown1Pane", "select-pane ; send-keys -X clear-selection"),
        ("MouseDrag1Pane", "select-pane ; send-keys -X begin-selection"),
        ("MouseDragEnd1Pane", "if-shell -F '\(isScrolledUp)' { \(copyAndStay) } { \(copyAndLeave) }"),
        ("DoubleClick1Pane", selectingByClicks("select-word")),
        ("TripleClick1Pane", selectingByClicks("select-line")),
        ("WheelUpPane", "select-pane ; send-keys -X -N 5 scroll-up"),
        ("WheelDownPane", "select-pane ; send-keys -X -N 5 scroll-down-and-cancel"),
        ("PPage", "send-keys -X page-up"),
        ("NPage", "send-keys -X page-down-and-cancel"),
        ("Escape", leave),
        ("C-c", leave),
        ("Any", "if-shell -F '\(isKeyboardInput)' { if-shell -F '\(hasUnreadFocusReport)' { \(readFocusReport) } { \(leaveAndTypeKey) } }"),
    ]

    /// tmux looks focus reports up as keys, so `Any` gets them too, but gives them no name to bind. These hooks run
    /// before the keys of the same read and count the reports that `Any` is about to get.
    static let focusReportHooks: [(name: String, command: String)] = ["client-focus-in", "client-focus-out"].map {
        ($0, "if-shell -F '#{pane_in_mode}' { set-option -pF \(unreadFocusReports) '#{e|+:0#{\(unreadFocusReports)},1}' }")
    }

    private static let unreadFocusReports = "@justsessions-unread-focus-reports"
    private static let isScrolledUp = "#{scroll_position}"
    private static let isKeyboardInput = "#{==:#{mouse_x},}"
    private static let hasUnreadFocusReport = "#{\(unreadFocusReports)}"
    private static let readFocusReport = "set-option -pF \(unreadFocusReports) '#{e|-:#{\(unreadFocusReports)},1}'"
    private static let leave = "send-keys -X cancel"
    private static let leaveAndTypeKey = "copy-mode -q ; send-keys"
    private static let copyAndLeave = "send-keys -X copy-pipe-and-cancel"
    private static let copyAndStay = "send-keys -X copy-pipe-no-clear ; send-keys -X stop-selection"

    private static func selectingByClicks(_ selection: String) -> String {
        let copyAndLeaveOnceTheSelectionWasSeen = "run-shell -d 0.3 ; \(copyAndLeave)"
        return "select-pane ; send-keys -X \(selection) ; "
            + "if-shell -F '\(isScrolledUp)' { \(copyAndStay) } { \(copyAndLeaveOnceTheSelectionWasSeen) }"
    }
}
