import Foundation
import JustSessionsPhoneProtocol
import Testing
import UserNotifications

@testable import JustSessions

struct PushNotificationDecryptorTests {
    private let pushKey = Data(repeating: 42, count: 32)

    private func placeholder(sealed: Data) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = "JustSessions"
        content.body = "A session needs you"
        content.userInfo = [PushNotificationDecryptor.sealedContentKey: sealed.base64EncodedString()]
        return content
    }

    @Test func sealedContentReplacesThePlaceholder() throws {
        let sealed = try PhonePushContent(sessionID: "claude/1f75", title: "Claude Code needs permission", body: "git push").sealed(
            with: pushKey)
        let decrypted = try #require(PushNotificationDecryptor.decryptedContent(of: placeholder(sealed: sealed), pushKey: pushKey))
        #expect(decrypted.title == "Claude Code needs permission")
        #expect(decrypted.body == "git push")
        #expect(decrypted.threadIdentifier == "claude/1f75")
        #expect(decrypted.userInfo[PushNotificationDecryptor.sessionIDKey] as? String == "claude/1f75")
        #expect(decrypted.userInfo[PushNotificationDecryptor.sealedContentKey] == nil)
    }

    @Test func aWrongKeyLeavesThePlaceholder() throws {
        let sealed = try PhonePushContent(sessionID: "s", title: "t", body: "b").sealed(with: Data(repeating: 1, count: 32))
        #expect(PushNotificationDecryptor.decryptedContent(of: placeholder(sealed: sealed), pushKey: pushKey) == nil)
    }
}
