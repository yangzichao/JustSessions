import Foundation

@testable import JustSessions

/// Where the tab of `TmuxHistoryTabFixture` runs its CLI.
protocol TmuxHistoryTabHost {
    var sessionHost: SessionHost { get }
    var projectPath: String { get }
    var tabCommand: NativeCLICommand { get }
    var keysTheCLIGot: String { get }
    func run(_ shellCommand: String)
    func setKeepsSelection(_ keepsSelection: Bool)
    func tmuxOutput(_ arguments: [String]) -> String
    func tearDown()
}

enum TmuxHistoryCLI {
    static let provider = ConversationProvider.codex

    static func script(keyReaderPath: String) -> String {
        """
        #!/bin/sh
        i=1; while [ $i -le 200 ]; do printf 'line %03d alpha beta gamma\\n' $i; i=$((i+1)); done
        printf '\\033[?2004h'
        exec "\(keyReaderPath)"
        """
    }

    /// `EDITOR` names vi, for which tmux would take its vi keys.
    static func environment(folder: String) -> [String: String] {
        ["KEY_LOG": "\(folder)/keys", "READY_MARKER": "\(folder)/ready", "KEY_BYTE_COUNT": "1000", "EDITOR": "vi"]
    }
}
