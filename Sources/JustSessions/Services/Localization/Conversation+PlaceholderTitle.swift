import Foundation

extension Conversation {
    var titleBeforeRenaming: String { titleBeforeRenaming(in: AppLocalization.chosenLocale) }

    func titleBeforeRenaming(in locale: @autoclosure () -> Locale) -> String {
        if suggestedTitle == ConversationMetadata.untitledConversationTitle {
            return AppLocalization.string("Untitled conversation", in: locale())
        }
        guard provider == .antigravity, suggestedTitle == AntigravityAdapter.fallbackTitle(forSessionID: sessionID) else {
            return suggestedTitle
        }
        return AppLocalization.string("Antigravity session \(AntigravityAdapter.shortened(sessionID: sessionID))", in: locale())
    }
}
