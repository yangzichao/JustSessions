import UIKit
import UserNotifications

final class PhoneAppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        AppLockModel.registerDefaults()
        Task { await PushPermissionRequester.registerIfAlreadyAllowed() }
        return true
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        PushRegistrationStore().save(deviceToken: deviceToken)
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let content = response.notification.request.content
        let sessionID = content.userInfo[PushNotificationDecryptor.sessionIDKey] as? String ?? content.threadIdentifier
        guard !sessionID.isEmpty else { return }
        await MainActor.run { SessionOpenRequests.shared.pendingSessionID = sessionID }
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }
}
