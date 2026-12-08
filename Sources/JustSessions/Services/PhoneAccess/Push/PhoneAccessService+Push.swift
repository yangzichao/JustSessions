import Foundation
import JustSessionsPhoneProtocol

extension PhoneAccessService {
    static let repeatedPushWindow: TimeInterval = 10

    func sessionWantsAttention(_ notification: SessionNotification, tmuxSessionName: String, isInView: Bool, now: Date = .now) {
        guard isEnabled, SessionNotificationSettingsStore.shared.preferences.allows(notification.reason),
            !isInView || MacUserPresence.isAway
        else { return }
        recentPushKeys = recentPushKeys.filter { now.timeIntervalSince($0.value) < Self.repeatedPushWindow }
        let key = "\(tmuxSessionName)|\(notification.reason)"
        guard recentPushKeys[key] == nil else { return }
        recentPushKeys[key] = now
        let content = PhonePushContent(sessionID: tmuxSessionName, title: notification.title, body: notification.body)
        let requests = pairedPhones.compactMap { try? PhonePushSender.request(for: content, to: $0) }
        guard !requests.isEmpty else { return }
        Task.detached(priority: .utility) {
            for request in requests { await PhonePushSender.send(request) }
        }
    }
}
