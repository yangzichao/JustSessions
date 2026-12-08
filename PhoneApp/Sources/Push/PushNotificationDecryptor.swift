import Foundation
import JustSessionsPhoneProtocol
import UserNotifications

enum PushNotificationDecryptor {
    static let sealedContentKey = "sealedContent"
    static let sessionIDKey = "sessionID"

    static func decryptedContent(of content: UNNotificationContent, pushKey: Data) -> UNNotificationContent? {
        guard let sealedText = content.userInfo[sealedContentKey] as? String,
            let sealed = Data(base64Encoded: sealedText),
            let pushContent = try? PhonePushContent(opening: sealed, with: pushKey),
            let decrypted = content.mutableCopy() as? UNMutableNotificationContent
        else { return nil }
        decrypted.title = pushContent.title
        decrypted.body = pushContent.body
        decrypted.threadIdentifier = pushContent.sessionID
        var userInfo = decrypted.userInfo
        userInfo.removeValue(forKey: sealedContentKey)
        userInfo[sessionIDKey] = pushContent.sessionID
        decrypted.userInfo = userInfo
        return decrypted
    }
}
