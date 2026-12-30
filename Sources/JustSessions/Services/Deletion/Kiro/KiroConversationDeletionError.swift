import Foundation

enum KiroConversationDeletionError: LocalizedError, Equatable {
    case failed(String)
    case didNotFinish
    case sourceStillPresent
    case stillRunning

    var errorDescription: String? {
        switch self {
        case .failed(let details): AppLocalization.string("Kiro CLI could not delete this session: \(details)")
        case .didNotFinish: AppLocalization.string("Kiro CLI did not finish deleting this session. Refresh and try again.")
        case .sourceStillPresent:
            AppLocalization.string(
                "Kiro CLI said it deleted this session but kept its files, as it does while a Kiro CLI runs the session. Quit that Kiro CLI, then delete the session again."
            )
        case .stillRunning: AppLocalization.string("A Kiro CLI is still running this session. Quit it, then delete the session again.")
        }
    }
}
