import Foundation

/// The keys and mouse of a tab scrolled up into its pane's history, which tmux calls copy mode. tmux's own bindings
/// leave copy mode, and so jump to the bottom, once a drag or double-click has copied, and drop what is typed or pasted
/// there.
enum TmuxHistoryKeys {
    struct Binding {
        let key: String
        let command: String
        var isMouse: Bool { ["Mouse", "Wheel", "Click"].contains(where: key.contains) }
    }

    static let keyboardAndMouseBindings: [Binding] = [
        Binding(
            key: "MouseDown1Pane",
            command: "select-pane ; if-shell -F '\(isSelectionKeptAtTheBottom)' { \(leave) } { send-keys -X clear-selection }"),
        Binding(key: "MouseDrag1Pane", command: "select-pane ; send-keys -X begin-selection"),
        Binding(key: "MouseDragEnd1Pane", command: "if-shell -F '\(keepsSelection)' { \(copyAndStay) } { \(copyAndLeave) }"),
        Binding(key: "DoubleClick1Pane", command: selectingByClicks("select-word")),
        Binding(key: "TripleClick1Pane", command: selectingByClicks("select-line")),
        Binding(key: "WheelUpPane", command: "select-pane ; send-keys -X -N 5 scroll-up"),
        Binding(key: "WheelDownPane", command: "select-pane ; send-keys -X -N 5 scroll-down-and-cancel ; \(leaveAtTheBottom)"),
        Binding(key: "PPage", command: "send-keys -X page-up"),
        Binding(key: "NPage", command: "send-keys -X page-down-and-cancel ; \(leaveAtTheBottom)"),
        Binding(key: "Escape", command: leave),
        Binding(key: "C-c", command: leave),
    ]

    /// tmux looks the mouse's other keys up too, and before 3.8 focus reports, so `Any` gets them with everything typed.
    static let anyOtherKeyCommand =
        "if-shell -F '\(isKeyboardInput)' { if-shell -F '\(hasUnreadFocusReport)' { \(readFocusReport) } { \(leaveAndTypeKey) } }"

    /// tmux gives a focus report no name to bind. Its focus hooks run before the keys of the same read, so they count the
    /// reports that `Any` is about to get. tmux 3.4 and 3.5 don't look up keys that arrive within a millisecond of each
    /// other, so a report they keep from `Any` stops counting before someone types.
    static let countFocusReport = "if-shell -F '\(looksFocusReportsUp)' { \(count(unreadFocusReports, forSeconds: 0.1)) }"

    static func count(_ paneOption: String, forSeconds seconds: Double) -> String {
        "set-option -pF \(paneOption) '#{e|+:0#{\(paneOption)},1}'"
            + " ; run-shell -b -d \(seconds) -C 'set-option -pu -t #{pane_id} \(paneOption)'"
    }

    static let isKeyboardInput = "#{==:#{mouse_x},}"
    private static let unreadFocusReports = "@justsessions-unread-focus-reports"
    private static let looksFocusReportsUp = "#{m/r:3[.][4-7],#{version}}"
    private static let isScrolledUp = "#{scroll_position}"
    private static let keepsSelection = "#{||:\(isScrolledUp),#{\(TmuxKeptSelection.option)}}"
    private static let isSelectionKeptAtTheBottom = "#{&&:#{selection_present},#{==:\(isScrolledUp),0}}"
    private static let hasUnreadFocusReport = "#{\(unreadFocusReports)}"
    private static let readFocusReport = "set-option -pF \(unreadFocusReports) '#{e|-:#{\(unreadFocusReports)},1}'"
    private static let leave = "send-keys -X cancel"
    /// tmux 3.8 stays in copy mode at the bottom, where the pane shows nothing new, while text is selected.
    private static let leaveAtTheBottom = "if-shell -F '#{==:#{scroll_position},0}' { \(leave) }"
    private static let leaveAndTypeKey = "copy-mode -q ; send-keys"
    private static let copyAndLeave = "send-keys -X copy-pipe-and-cancel"
    private static let copyAndStay = "send-keys -X copy-pipe-no-clear ; send-keys -X stop-selection"

    static func selectingByClicks(_ selection: String) -> String {
        let copyAndLeaveOnceTheSelectionWasSeen = "run-shell -d 0.3 ; \(copyAndLeave)"
        return "select-pane ; send-keys -X \(selection) ; "
            + "if-shell -F '\(keepsSelection)' { \(copyAndStay) } { \(copyAndLeaveOnceTheSelectionWasSeen) }"
    }
}
