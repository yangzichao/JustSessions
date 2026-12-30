import Foundation

enum ConversationExportError: LocalizedError {
    case emptySelection
    case noMessages(ConversationExportSelection)
    case unreadable(ConversationExportSelection, reason: String)
    case clipboardUnavailable

    var errorDescription: String? {
        switch self {
        case .emptySelection: AppLocalization.string("Choose a conversation to copy or export.")
        case .noMessages(let selection): AppLocalization.string("“\(selection.title)” has no saved messages yet.")
        case .unreadable(let selection, let reason): AppLocalization.string("Could not read “\(selection.title)”: \(reason)")
        case .clipboardUnavailable: AppLocalization.string("Could not write the conversation to the clipboard.")
        }
    }
}
