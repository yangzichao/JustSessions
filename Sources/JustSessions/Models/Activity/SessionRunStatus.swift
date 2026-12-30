import Foundation

enum SessionRunStatus: Equatable {
    case running(CLIActivity?)
    case finishedUnseen
    case ended
    case waitingToBeShown

    func summary(in locale: Locale = AppLocalization.chosenLocale) -> String {
        switch self {
        case .running(.working): AppLocalization.string("Working", in: locale)
        case .running(.needsInput(let reason?)): AppLocalization.string("Needs your input (\(reason))", in: locale)
        case .running(.needsInput(nil)): AppLocalization.string("Needs your input", in: locale)
        case .running(.idle): AppLocalization.string("Idle, waiting for your next prompt", in: locale)
        case .running(nil): AppLocalization.string("Running", in: locale)
        case .finishedUnseen: AppLocalization.string("Finished its turn, not seen yet", in: locale)
        case .ended: AppLocalization.string("Ended", in: locale)
        case .waitingToBeShown: AppLocalization.string("Reopened from last time; starts when you select its tab", in: locale)
        }
    }

    func markingUnseenFinishedTurn(_ hasUnseenFinishedTurn: Bool) -> Self {
        guard hasUnseenFinishedTurn else { return self }
        switch self {
        case .running(.idle), .running(nil): return .finishedUnseen
        default: return self
        }
    }
}
