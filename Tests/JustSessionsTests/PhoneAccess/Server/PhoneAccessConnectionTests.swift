import CryptoKit
import Foundation
import JustSessionsPhoneProtocol
import Testing

@testable import JustSessions

struct PhoneAccessConnectionTests {
    private final class Harness: @unchecked Sendable {
        let macKey = Curve25519.KeyAgreement.PrivateKey()
        let listener: PhoneAccessListener
        let received = LockedValue<[PhoneClientMessage]>([])
        let closedCount = LockedValue(0)
        let connections = LockedValue<[PhoneAccessConnection]>([])

        init() throws {
            listener = try PhoneAccessListener(port: 0, macName: "Test Mac", macKey: macKey, advertisesOnBonjour: false)
        }

        func start() async throws -> UInt16 {
            let listening = LockedValue(false)
            listener.start(
                onStatus: { if $0 == .listening { listening.update { $0 = true } } },
                onConnection: { [self] connection in
                    connection.onMessage = { message in
                        self.received.update { $0.append(message) }
                        connection.send(.refused(.viewOnly))
                    }
                    connection.onClose = { self.closedCount.update { $0 += 1 } }
                    connections.update { $0.append(connection) }
                    connection.start()
                }
            )
            try await waitUntil { listening.value }
            return try #require(listener.port)
        }
    }

    private static func waitUntil(timeout: Duration = .seconds(10), _ condition: () -> Bool) async throws {
        let deadline = ContinuousClock.now + timeout
        while !condition(), ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(10)) }
        #expect(condition())
    }

    private func waitUntil(_ condition: () -> Bool) async throws {
        try await Self.waitUntil(condition)
    }

    @Test func aPhoneHandshakesAndExchangesSealedMessages() async throws {
        let harness = try Harness()
        let port = try await harness.start()
        defer { harness.listener.stop() }
        let socket = URLSession.shared.webSocketTask(with: try #require(URL(string: "ws://127.0.0.1:\(port)")))
        socket.resume()
        defer { socket.cancel(with: .goingAway, reason: nil) }

        let handshake = try SecureChannelClientHandshake(macPublicKey: harness.macKey.publicKey.rawRepresentation)
        try await socket.send(.string(String(decoding: try JSONEncoder().encode(handshake.hello), as: UTF8.self)))
        guard case .string(let serverHelloText) = try await socket.receive() else {
            Issue.record("The server hello was not text")
            return
        }
        var session = try handshake.finish(with: try JSONDecoder().decode(SecureChannelServerHello.self, from: Data(serverHelloText.utf8)))

        let message = PhoneClientMessage.followTranscript(sessionID: "justsessions-claude-1")
        let payload = try PhoneProtocolCoding.makeEncoder().encode(message)
        try await socket.send(.data(try session.seal(SecureFrame(kind: .message, payload: payload))))
        guard case .data(let sealedReply) = try await socket.receive() else {
            Issue.record("The reply was not binary")
            return
        }
        let reply = try session.open(sealedReply)
        #expect(try PhoneProtocolCoding.makeDecoder().decode(PhoneServerMessage.self, from: reply.payload) == .refused(.viewOnly))
        #expect(harness.received.value == [message])
    }

    @Test func aFrameSealedWithTheWrongKeysClosesTheConnection() async throws {
        let harness = try Harness()
        let port = try await harness.start()
        defer { harness.listener.stop() }
        let socket = URLSession.shared.webSocketTask(with: try #require(URL(string: "ws://127.0.0.1:\(port)")))
        socket.resume()
        defer { socket.cancel(with: .goingAway, reason: nil) }

        let handshake = try SecureChannelClientHandshake(macPublicKey: Curve25519.KeyAgreement.PrivateKey().publicKey.rawRepresentation)
        try await socket.send(.string(String(decoding: try JSONEncoder().encode(handshake.hello), as: UTF8.self)))
        guard case .string(let serverHelloText) = try await socket.receive() else {
            Issue.record("The server hello was not text")
            return
        }
        var session = try handshake.finish(with: try JSONDecoder().decode(SecureChannelServerHello.self, from: Data(serverHelloText.utf8)))
        let payload = try PhoneProtocolCoding.makeEncoder().encode(PhoneClientMessage.followTranscript(sessionID: nil))
        try await socket.send(.data(try session.seal(SecureFrame(kind: .message, payload: payload))))
        try await waitUntil { harness.closedCount.value == 1 }
        #expect(harness.received.value.isEmpty)
    }
}
