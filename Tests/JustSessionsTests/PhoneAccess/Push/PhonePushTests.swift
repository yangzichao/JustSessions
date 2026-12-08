import Foundation
import JustSessionsPhoneProtocol
import Testing

@testable import JustSessions

struct PhonePushTests {
    private func phone(push: PhonePushRegistration?) -> PairedPhone {
        PhonePairingCredentials.make().pairedPhone(named: "iPhone", pushRegistration: push, at: .now)
    }

    @Test func theRelayRequestCarriesOnlyCiphertextThePhoneCanOpen() throws {
        let phone = phone(push: PhonePushRegistration(deviceToken: "token", environment: .production))
        let content = PhonePushContent(sessionID: "justsessions-claude-1", title: "Refactor", body: "Run git push?")
        let request = try #require(try PhonePushSender.request(for: content, to: phone))
        #expect(request.pushToken == "token")
        #expect(request.environment == .production)
        let sealed = try #require(Data(base64Encoded: request.ciphertext))
        #expect(try PhonePushContent(opening: sealed, with: phone.pushKey) == content)
        #expect(!String(decoding: try JSONEncoder().encode(request), as: UTF8.self).contains("Refactor"))
        #expect(throws: (any Error).self) { try PhonePushContent(opening: sealed, with: Data(repeating: 0, count: 32)) }
    }

    @Test func aPhoneWithoutAPushTokenGetsNoPush() throws {
        let content = PhonePushContent(sessionID: "s", title: "t", body: "b")
        #expect(try PhonePushSender.request(for: content, to: phone(push: nil)) == nil)
    }

    @Test func longTitlesAndBodiesAreCut() {
        let content = PhonePushContent(sessionID: "s", title: String(repeating: "t", count: 200), body: String(repeating: "b", count: 400))
        #expect(content.title.count == PhonePushContent.maximumTitleLength)
        #expect(content.body.count == PhonePushContent.maximumBodyLength)
    }
}
