/// `RemoteTmuxAttachScript` prints this right before it starts a tmux that reads `EscapeKeyBytes.readByTmuxWhateverFollows`,
/// and the tab listens for it. Terminals ignore an OSC number they don't know.
struct HostTmuxEscapeKeyAnnouncement {
    static let printfFormat = #"\033]7733;justsessions-tmux-reads-encoded-esc\007"#

    private static let announcedBytes = Array("\u{1B}]7733;justsessions-tmux-reads-encoded-esc\u{07}".utf8)
    /// Room for what a host's startup files print first.
    private static let outputByteCountListenedTo = 65_536

    private(set) var isHeard = false
    private var matchedByteCount = 0
    private var remainingByteCount = outputByteCountListenedTo

    var isStillListening: Bool { !isHeard && remainingByteCount > 0 }

    mutating func listen(to output: ArraySlice<UInt8>) {
        for byte in output {
            guard isStillListening else { return }
            remainingByteCount -= 1
            if byte == Self.announcedBytes[matchedByteCount] {
                matchedByteCount += 1
            } else {
                matchedByteCount = byte == Self.announcedBytes[0] ? 1 : 0
            }
            isHeard = matchedByteCount == Self.announcedBytes.count
        }
    }
}
