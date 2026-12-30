import Foundation

enum ConversationDeletionError: LocalizedError, Equatable {
    case invalidSource
    case missingSource
    case sourceMismatch
    case activeTerminal
    case codexFailed(String)
    case codexDidNotFinish
    case codexBranchesRemain
    case sourceStillPresent

    var errorDescription: String? {
        switch self {
        case .invalidSource: AppLocalization.string("The session file is outside the expected history folder. Refresh and try again.")
        case .missingSource: AppLocalization.string("The session file is no longer present. Refresh the conversation list.")
        case .sourceMismatch: AppLocalization.string("The session file no longer matches this session. Refresh and try again.")
        case .activeTerminal:
            AppLocalization.string("Close this conversation's terminal tab, or end it on its remote host, before deleting it.")
        case .codexFailed(let details): AppLocalization.string("Codex could not delete this session: \(details)")
        case .codexDidNotFinish: AppLocalization.string("Codex did not finish deleting this session. Refresh and try again.")
        case .codexBranchesRemain:
            AppLocalization.string("A branch of this session still uses it. Delete its branches first, also those archived in Codex.")
        case .sourceStillPresent:
            AppLocalization.string("Codex reported success, but the session file is still present. Refresh and try again.")
        }
    }
}
