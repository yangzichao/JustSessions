import CryptoKit
import Foundation
import JustSessionsPhoneProtocol
import Network
import os

final class LoopbackMacServer: Sendable {
    enum HelloAnswer: Sendable {
        case welcome(PhoneWelcome)
        case refuse(PhoneRefusal)
    }

    let macKey = Curve25519.KeyAgreement.PrivateKey()
    private let listener: NWListener
    private let queue = DispatchQueue(label: "loopback-mac-server")
    private let helloAnswer: HelloAnswer
    private let connections = OSAllocatedUnfairLock<[LoopbackServerConnection]>(initialState: [])

    init(helloAnswer: HelloAnswer) throws {
        self.helloAnswer = helloAnswer
        let webSocketOptions = NWProtocolWebSocket.Options()
        let parameters = NWParameters.tcp
        parameters.defaultProtocolStack.applicationProtocols.insert(webSocketOptions, at: 0)
        parameters.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
        listener = try NWListener(using: parameters)
    }

    var macPublicKey: Data { macKey.publicKey.rawRepresentation }

    func start() async throws -> UInt16 {
        listener.newConnectionHandler = { [self] connection in
            let serverConnection = LoopbackServerConnection(connection: connection, macKey: macKey, helloAnswer: helloAnswer, queue: queue)
            connections.withLock { $0.append(serverConnection) }
            serverConnection.start()
        }
        let hasResumed = OSAllocatedUnfairLock(initialState: false)
        return try await withCheckedThrowingContinuation { continuation in
            listener.stateUpdateHandler = { [listener] state in
                let result: Result<UInt16, any Error>?
                switch state {
                case .ready: result = listener.port.map { .success($0.rawValue) } ?? .failure(CancellationError())
                case .failed(let error): result = .failure(error)
                default: result = nil
                }
                guard let result,
                    hasResumed.withLock({ resumed in
                        defer { resumed = true }
                        return !resumed
                    })
                else { return }
                continuation.resume(with: result)
            }
            listener.start(queue: queue)
        }
    }

    func stop() {
        listener.cancel()
        connections.withLock { connections in
            for connection in connections { connection.connection.cancel() }
        }
    }
}

final class LoopbackServerConnection: @unchecked Sendable {
    let connection: NWConnection
    private let macKey: Curve25519.KeyAgreement.PrivateKey
    private let helloAnswer: LoopbackMacServer.HelloAnswer
    private let queue: DispatchQueue
    private var session: SecureChannelSession?

    init(
        connection: NWConnection, macKey: Curve25519.KeyAgreement.PrivateKey, helloAnswer: LoopbackMacServer.HelloAnswer,
        queue: DispatchQueue
    ) {
        self.connection = connection
        self.macKey = macKey
        self.helloAnswer = helloAnswer
        self.queue = queue
    }

    func start() {
        connection.start(queue: queue)
        receive()
    }

    private func receive() {
        connection.receiveMessage { [self] content, context, _, error in
            guard error == nil, let content else { return }
            let metadata = context?.protocolMetadata(definition: NWProtocolWebSocket.definition) as? NWProtocolWebSocket.Metadata
            if metadata?.opcode == .text {
                guard let hello = try? PhoneProtocolCoding.makeDecoder().decode(SecureChannelClientHello.self, from: content),
                    let response = try? SecureChannelServerHandshake.respond(to: hello, macKey: macKey)
                else { return }
                session = response.session
                send(try! PhoneProtocolCoding.makeEncoder().encode(response.hello), opcode: .text)
            } else if metadata?.opcode == .binary, var session, let frame = try? session.open(content) {
                self.session = session
                switch try? PhoneProtocolCoding.makeDecoder().decode(PhoneClientMessage.self, from: frame.payload) {
                case .hello:
                    switch helloAnswer {
                    case .welcome(let welcome): reply(.welcome(welcome))
                    case .refuse(let refusal): reply(.refused(refusal))
                    }
                case .sendText(let sessionID, let text):
                    reply(.transcript(sessionID: sessionID, messages: [PhoneTranscriptMessage(role: .user, text: text)]))
                default:
                    break
                }
            }
            receive()
        }
    }

    private func reply(_ message: PhoneServerMessage) {
        guard var session, let payload = try? PhoneProtocolCoding.makeEncoder().encode(message),
            let sealed = try? session.seal(SecureFrame(kind: .message, payload: payload))
        else { return }
        self.session = session
        send(sealed, opcode: .binary)
    }

    private func send(_ content: Data, opcode: NWProtocolWebSocket.Opcode) {
        let context = NWConnection.ContentContext(identifier: "frame", metadata: [NWProtocolWebSocket.Metadata(opcode: opcode)])
        connection.send(content: content, contentContext: context, isComplete: true, completion: .idempotent)
    }
}
