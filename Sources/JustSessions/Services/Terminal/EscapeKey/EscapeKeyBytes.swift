enum EscapeKeyBytes {
    static let typed: [UInt8] = [0x1B]

    /// xterm's modifyOtherKeys form with no modifier. tmux 3.2a to 3.8 read it as Esc whatever bytes follow at once, and
    /// hand the program the plain byte; 1.8 to 3.0a pass it on as it is.
    static let readByTmuxWhateverFollows = Array("\u{1B}[27;1;27~".utf8)
}
