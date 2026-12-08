import CryptoKit
import Foundation
import JustSessionsPhoneProtocol
import Testing

@testable import JustSessions

@Suite(.serialized)
struct ControlChannelLoopbackTests {
    private let hello = PhoneHello(deviceID: "device-1", token: "token-1", appVersion: "1.0", push: nil)

    @Test func helloOverTheEncryptedWebSocketGetsTheWelcome() async throws {
        let welcome = PhoneWelcome(macName: "Studio", canType: true, endpoints: ["192.168.1.20"])
        let server = try LoopbackMacServer(helloAnswer: .welcome(welcome))
        let port = try await server.start()
        defer { server.stop() }
        let established = try await ControlChannelOpener.open(
            candidate: .address("127.0.0.1", port: port), macPublicKey: server.macPublicKey, hello: hello)
        #expect(established.welcome == welcome)
        established.channel.close()
    }

    @Test func messagesKeepFlowingBothWaysAfterTheWelcome() async throws {
        let server = try LoopbackMacServer(helloAnswer: .welcome(PhoneWelcome(macName: "Studio", canType: true, endpoints: [])))
        let port = try await server.start()
        defer { server.stop() }
        let established = try await ControlChannelOpener.open(
            candidate: .address("127.0.0.1", port: port), macPublicKey: server.macPublicKey, hello: hello)
        defer { established.channel.close() }
        for text in ["first", "second", "第三条"] {
            try established.channel.send(.sendText(sessionID: "claude/1", text: text))
        }
        var echoedTexts: [String] = []
        for try await frame in established.channel.frames {
            if case .transcript(_, let messages) = frame.decodedServerMessage() { echoedTexts += messages.map(\.text) }
            if echoedTexts.count == 3 { break }
        }
        #expect(echoedTexts == ["first", "second", "第三条"])
    }

    @Test func notTrustedEndsTheAttemptDecisively() async throws {
        let server = try LoopbackMacServer(helloAnswer: .refuse(.notTrusted))
        let port = try await server.start()
        defer { server.stop() }
        await #expect(throws: MacNoLongerTrustsPhone.self) {
            try await ControlChannelOpener.open(
                candidate: .address("127.0.0.1", port: port), macPublicKey: server.macPublicKey, hello: hello)
        }
    }

    @Test func aDifferentMacKeyCannotCompleteTheChannel() async throws {
        let server = try LoopbackMacServer(helloAnswer: .welcome(PhoneWelcome(macName: "Impostor", canType: true, endpoints: [])))
        let port = try await server.start()
        defer { server.stop() }
        let expectedKey = Curve25519.KeyAgreement.PrivateKey().publicKey.rawRepresentation
        await #expect(throws: (any Error).self) {
            try await ControlChannelOpener.open(candidate: .address("127.0.0.1", port: port), macPublicKey: expectedKey, hello: hello)
        }
    }
}
