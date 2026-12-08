import Foundation
import JustSessionsPhoneProtocol
import Network
import os

final class SecureMessageChannel: Sendable {
    enum ChannelError: Error {
        case handshakeMissing
        case unexpectedTextFrame
    }

    let frames: AsyncThrowingStream<SecureFrame, any Error>
    private let transport: WebSocketTransport
    private let sendingSession: OSAllocatedUnfairLock<SecureChannelSession>

    private init(transport: WebSocketTransport, session: SecureChannelSession, frames: AsyncThrowingStream<SecureFrame, any Error>) {
        self.transport = transport
        self.sendingSession = OSAllocatedUnfairLock(initialState: session)
        self.frames = frames
    }

    static func open(endpoint: NWEndpoint, macPublicKey: Data) async throws -> SecureMessageChannel {
        let transport = WebSocketTransport(endpoint: endpoint)
        do {
            try await transport.open()
            let handshake = try SecureChannelClientHandshake(macPublicKey: macPublicKey)
            let helloData = try PhoneProtocolCoding.makeEncoder().encode(handshake.hello)
            transport.send(text: String(decoding: helloData, as: UTF8.self))
            let serverHelloText = try await firstTextMessage(from: transport)
            let serverHello = try PhoneProtocolCoding.makeDecoder().decode(SecureChannelServerHello.self, from: Data(serverHelloText.utf8))
            let session = try handshake.finish(with: serverHello)
            return SecureMessageChannel(
                transport: transport, session: session, frames: decryptedFrames(session: session, transport: transport))
        } catch {
            transport.close()
            throw error
        }
    }

    func send(_ message: PhoneClientMessage) throws {
        let payload = try PhoneProtocolCoding.makeEncoder().encode(message)
        try send(SecureFrame(kind: .message, payload: payload))
    }

    func send(terminalBytes: Data) throws {
        try send(SecureFrame(kind: .terminalBytes, payload: terminalBytes))
    }

    func sendAndWaitUntilProcessed(_ message: PhoneClientMessage) async throws {
        let payload = try PhoneProtocolCoding.makeEncoder().encode(message)
        let frame = SecureFrame(kind: .message, payload: payload)
        let sealed = try sendingSession.withLock { session in try session.seal(frame) }
        await transport.sendAndWaitUntilProcessed(binary: sealed)
    }

    func close() {
        transport.close()
    }

    private func send(_ frame: SecureFrame) throws {
        try sendingSession.withLock { session in
            transport.send(binary: try session.seal(frame))
        }
    }

    private static func firstTextMessage(from transport: WebSocketTransport) async throws -> String {
        for try await message in transport.messages {
            guard case .text(let text) = message else { throw ChannelError.handshakeMissing }
            return text
        }
        throw ChannelError.handshakeMissing
    }

    private static func decryptedFrames(session: SecureChannelSession, transport: WebSocketTransport) -> AsyncThrowingStream<
        SecureFrame, any Error
    > {
        AsyncThrowingStream { continuation in
            let reader = Task {
                var receivingSession = session
                do {
                    for try await message in transport.messages {
                        guard case .binary(let sealed) = message else { throw ChannelError.unexpectedTextFrame }
                        continuation.yield(try receivingSession.open(sealed))
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
                transport.close()
            }
            continuation.onTermination = { _ in
                reader.cancel()
                transport.close()
            }
        }
    }
}

extension SecureFrame {
    func decodedServerMessage() -> PhoneServerMessage? {
        guard kind == .message else { return nil }
        return try? PhoneProtocolCoding.makeDecoder().decode(PhoneServerMessage.self, from: payload)
    }
}
