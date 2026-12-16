import Testing

@testable import JustSessions

/// The tabs that `TmuxMouseSelectionTests` expects the same of. Set `JUSTSESSIONS_LIVE_SSH_HOST` to an SSH host with
/// tmux 3.4 or later to open them there too.
struct TmuxHistoryTab: CustomTestStringConvertible, Sendable {
    enum Host: CaseIterable { case thisMac, sshHostStandIn, liveSSHHost }

    let host: Host
    let engine: TerminalEngine

    var testDescription: String { "\(engine.rawValue) on \(host)" }

    static let all = Host.allCases.filter { $0 != .liveSSHHost || LiveSSHTmuxHost.host != nil }.flatMap { tabs(on: $0) }

    static let onAnSSHHost = all.filter { $0.host != .thisMac }

    private static func tabs(on host: Host) -> [TmuxHistoryTab] {
        TerminalEngine.allCases.map { TmuxHistoryTab(host: host, engine: $0) }
    }
}
