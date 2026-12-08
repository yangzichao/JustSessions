import CoreGraphics
import Foundation

enum MacUserPresence {
    static let awayAfterIdleInterval: TimeInterval = 60

    static var isAway: Bool {
        isScreenLocked || secondsSinceLastInput >= awayAfterIdleInterval
    }

    private static var isScreenLocked: Bool {
        guard let session = CGSessionCopyCurrentDictionary() as? [String: Any] else { return false }
        return session["CGSSessionScreenIsLocked"] as? Bool ?? false
    }

    private static var secondsSinceLastInput: TimeInterval {
        guard let anyInput = CGEventType(rawValue: UInt32.max) else { return 0 }
        return CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: anyInput)
    }
}
