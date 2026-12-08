import Foundation
import UserNotifications

final class NotificationService: UNNotificationServiceExtension {
    override func didReceive(_ request: UNNotificationRequest, withContentHandler contentHandler: @escaping (UNNotificationContent) -> Void)
    {
        guard let pushKey = PairedMacStore().load()?.pushKey,
            let decrypted = PushNotificationDecryptor.decryptedContent(of: request.content, pushKey: pushKey)
        else {
            contentHandler(request.content)
            return
        }
        contentHandler(decrypted)
    }
}
