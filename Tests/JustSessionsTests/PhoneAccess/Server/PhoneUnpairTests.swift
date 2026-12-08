import CryptoKit
import Foundation
import JustSessionsPhoneProtocol
import Testing

@testable import JustSessions

@MainActor
struct PhoneUnpairTests {
    @MainActor
    private final class AcceptedClients {
        let service: PhoneAccessService
        private(set) var clients: [PhoneAccessClient] = []

        init(service: PhoneAccessService) {
            self.service = service
        }

        func accept(_ connection: PhoneAccessConnection) {
            let client = PhoneAccessClient(connection: connection, service: service)
            clients.append(client)
            client.start()
        }
    }

    private struct PhoneSide {
        let socket: URLSessionWebSocketTask
        var session: SecureChannelSession

        static func connect(port: UInt16, macPublicKey: Data) async throws -> PhoneSide {
            let socket = URLSession.shared.webSocketTask(with: try #require(URL(string: "ws://127.0.0.1:\(port)")))
            socket.resume()
            let handshake = try SecureChannelClientHandshake(macPublicKey: macPublicKey)
            try await socket.send(.string(String(decoding: try JSONEncoder().encode(handshake.hello), as: UTF8.self)))
            guard case .string(let serverHelloText) = try await socket.receive() else { throw URLError(.badServerResponse) }
            let serverHello = try JSONDecoder().decode(SecureChannelServerHello.self, from: Data(serverHelloText.utf8))
            return PhoneSide(socket: socket, session: try handshake.finish(with: serverHello))
        }

        mutating func send(_ message: PhoneClientMessage) async throws {
            let payload = try PhoneProtocolCoding.makeEncoder().encode(message)
            try await socket.send(.data(try session.seal(SecureFrame(kind: .message, payload: payload))))
        }

        mutating func receive() async throws -> PhoneServerMessage {
            guard case .data(let sealed) = try await socket.receive() else { throw URLError(.badServerResponse) }
            return try PhoneProtocolCoding.makeDecoder().decode(PhoneServerMessage.self, from: try session.open(sealed).payload)
        }
    }

    @Test func aConnectedPhoneThatUnpairsIsForgottenByTheMac() async throws {
        let defaults = try IsolatedUserDefaults()
        defer { defaults.removeSuite() }
        let service = PhoneAccessService(defaults: defaults.userDefaults)
        service.showPairingOffer()
        let offer = try #require(service.pairingOffer)
        let request = PhonePairingRequest(code: offer.code.base64URLEncodedString, deviceName: "Test iPhone", push: nil)
        let claim = try #require(service.claimPairingOffer(with: request))
        service.answerPendingPairing(allowing: true)
        let grant = try #require(await service.grant(for: claim))
        #expect(service.pairedPhones.map(\.id) == [grant.deviceID])

        let macKey = Curve25519.KeyAgreement.PrivateKey()
        let listener = try PhoneAccessListener(port: 0, macName: "Test Mac", macKey: macKey, advertisesOnBonjour: false)
        defer { listener.stop() }
        let accepted = AcceptedClients(service: service)
        let listening = LockedValue(false)
        listener.start(
            onStatus: { if $0 == .listening { listening.update { $0 = true } } },
            onConnection: { connection in
                DispatchQueue.main.async { MainActor.assumeIsolated { accepted.accept(connection) } }
            }
        )
        try await waitUntil { listening.value }

        var phone = try await PhoneSide.connect(port: try #require(listener.port), macPublicKey: macKey.publicKey.rawRepresentation)
        defer { phone.socket.cancel(with: .goingAway, reason: nil) }
        try await phone.send(.hello(PhoneHello(deviceID: grant.deviceID, token: grant.token, appVersion: "1.0", push: nil)))
        guard case .welcome = try await phone.receive() else {
            Issue.record("The Mac did not welcome the paired phone")
            return
        }
        try await phone.send(.unpair)
        try await waitUntil { service.pairedPhones.isEmpty }
        let staleHello = PhoneHello(deviceID: grant.deviceID, token: grant.token, appVersion: "1.0", push: nil)
        #expect(service.authenticate(staleHello) == nil)
    }

    private func waitUntil(timeout: Duration = .seconds(30), _ condition: () -> Bool) async throws {
        let deadline = ContinuousClock.now + timeout
        while !condition(), ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(10)) }
        #expect(condition())
    }
}
