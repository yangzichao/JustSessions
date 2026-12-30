import Foundation

enum OpenCodeConversationDeletionError: LocalizedError, Equatable {
    case failed(String)
    case didNotFinish
    case sessionStillPresent

    var errorDescription: String? {
        switch self {
        case .failed(let details): AppLocalization.string("OpenCode could not delete this session: \(details)")
        case .didNotFinish: AppLocalization.string("OpenCode did not finish deleting this session. Refresh and try again.")
        case .sessionStillPresent:
            AppLocalization.string("OpenCode reported success, but the session is still in its database. Refresh and try again.")
        }
    }
}
