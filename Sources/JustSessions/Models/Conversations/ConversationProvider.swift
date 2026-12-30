import Foundation

enum ConversationProvider: String, CaseIterable, Codable, Identifiable, Sendable {
    case claude = "Claude Code"
    case codex = "Codex"
    case antigravity = "Antigravity"
    case kiro = "Kiro CLI"
    case opencode = "OpenCode"
    case pi = "Pi"

    var id: String { rawValue }
    var executableName: String {
        switch self {
        case .claude: "claude"
        case .codex: "codex"
        case .antigravity: "agy"
        case .kiro: "kiro-cli"
        case .opencode: "opencode"
        case .pi: "pi"
        }
    }

    var newSessionTabTitle: String { AppLocalization.string("New \(rawValue) session") }

    var supportsBranchFromLauncher: Bool {
        switch self {
        case .claude, .codex, .opencode, .pi: true
        case .antigravity, .kiro: false
        }
    }

    /// Whether a new session's tab on this Mac is linked to the first session that appears in its project after it
    /// started, as on SSH hosts. The other tools leave evidence of the session a process writes; see
    /// `NewSessionFileFinder`. These write their sessions without keeping the file open, or into a database that
    /// every session shares. A Pi or OpenCode tab that the app started with its reporting extension then moves to the
    /// session its CLI reports; see `followLiveSessions`.
    var linksNewSessionsByAppearance: Bool {
        switch self {
        case .claude, .codex, .antigravity: false
        case .kiro, .opencode, .pi: true
        }
    }

    func isValidSessionID(_ value: String) -> Bool {
        switch self {
        case .opencode:
            guard value.hasPrefix("ses_") else { return false }
            let suffix = value.dropFirst("ses_".count)
            return (8...64).contains(suffix.count) && suffix.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber) }
        case .kiro:
            return ConversationMetadata.isValidSessionID(value) || KiroV3Session.isSessionID(value)
        case .claude, .codex, .antigravity, .pi:
            return ConversationMetadata.isValidSessionID(value)
        }
    }
}
