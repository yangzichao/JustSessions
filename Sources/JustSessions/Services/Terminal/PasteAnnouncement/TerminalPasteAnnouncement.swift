import Foundation

/// Repeats the terminal's last focus report right before a bracketed paste, which tells an SSH host's tmux to leave the
/// pane's history before the paste arrives; see `RemoteTmuxHistoryKeys`. tmux passes a program only a change of focus,
/// so the program never hears of it. A terminal that never reported its focus, as nothing in it asked, announces
/// nothing.
struct TerminalPasteAnnouncement {
    /// tmux 3.4 and 3.5 turn focus reports on up to four times as a client attaches, and the terminal answers each.
    static let focusReportCount = 8
    private static let focusReports: [[UInt8]] = [Array("\u{1B}[I".utf8), Array("\u{1B}[O".utf8)]

    private var lastFocusReport: [UInt8] = []

    mutating func announcingPaste(in sentBytes: [UInt8]) -> [UInt8] {
        if let focusReport = Self.focusReports.first(where: { $0 == sentBytes }) { lastFocusReport = focusReport }
        guard sentBytes.starts(with: TerminalFileDropPaste.bracketedPasteStart) else { return sentBytes }
        return Array(repeatElement(lastFocusReport, count: Self.focusReportCount).joined()) + sentBytes
    }
}
