import UIKit
import UserNotifications

enum PushPermissionRequester {
    @MainActor
    static func requestAndRegister() async {
        #if DEBUG
            if LaunchOptions.skipsNotificationPrompt { return }
        #endif
        let granted = (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        if granted { UIApplication.shared.registerForRemoteNotifications() }
    }

    @MainActor
    static func registerIfAlreadyAllowed() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        if settings.authorizationStatus == .authorized { UIApplication.shared.registerForRemoteNotifications() }
    }
}
