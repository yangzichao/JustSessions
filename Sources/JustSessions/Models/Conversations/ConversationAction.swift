import Foundation

enum ConversationAction: Sendable, CaseIterable {
    case new
    case resume
    case branch

    var startsNewSession: Bool { self != .resume }

    func localizedName(in locale: Locale) -> String {
        switch self {
        case .new: AppLocalization.string("New session", in: locale)
        case .resume: AppLocalization.string("Resume", in: locale)
        case .branch: AppLocalization.string("Branch", in: locale)
        }
    }
}
