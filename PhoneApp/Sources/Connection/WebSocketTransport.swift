import Foundation
import Network
import os

final class WebSocketTransport: Sendable {
    enum Message: Sendable {
        case text(String)
        case binary(Data)
    }

    enum TransportError: Error {
        case connectionFailed(NWError?)
        case closed
    }

    private static let maximumMessageByteCount = 16 * 1024 * 1024

    let messages: AsyncThrowingStream<Message, any Error>
    private let messageContinuation: AsyncThrowingStream<Message, any Error>.Continuation
    private let connection: NWConnection
    private let queue = DispatchQueue(label: "dev.zichaoyang.justsessions.phone.websocket")
    private let openContinuation = OSAllocatedUnfairLock<CheckedContinuation<Void, any Error>?>(initialState: nil)

    init(endpoint: NWEndpoint) {
        let webSocketOptions = NWProtocolWebSocket.Options()
        webSocketOptions.autoReplyPing = true
        webSocketOptions.maximumMessageSize = Self.maximumMessageByteCount
        let tcpOptions = NWProtocolTCP.Options()
        tcpOptions.connectionTimeout = 6
        tcpOptions.enableKeepalive = true
        tcpOptions.keepaliveIdle = 15
        let parameters = NWParameters(tls: nil, tcp: tcpOptions)
        parameters.defaultProtocolStack.applicationProtocols.insert(webSocketOptions, at: 0)
        connection = NWConnection(to: endpoint, using: parameters)
        (messages, messageContinuation) = AsyncThrowingStream.makeStream(of: Message.self)
    }

    func open() async throws {
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
                openContinuation.withLock { $0 = continuation }
                connection.stateUpdateHandler = { [weak self] state in self?.handle(state) }
                connection.start(queue: queue)
            }
        } onCancel: {
            connection.cancel()
        }
    }

    func send(text: String) {
        send(Data(text.utf8), opcode: .text)
    }

    func send(binary: Data) {
        send(binary, opcode: .binary)
    }

    func sendAndWaitUntilProcessed(binary: Data) async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            send(binary, opcode: .binary) { continuation.resume() }
        }
    }

    func close() {
        connection.cancel()
    }

    private func send(_ content: Data, opcode: NWProtocolWebSocket.Opcode, onProcessed: (@Sendable () -> Void)? = nil) {
        let metadata = NWProtocolWebSocket.Metadata(opcode: opcode)
        let context = NWConnection.ContentContext(identifier: "frame", metadata: [metadata])
        connection.send(
            content: content, contentContext: context, isComplete: true,
            completion: .contentProcessed { [weak self] error in
                onProcessed?()
                guard let self, let error else { return }
                messageContinuation.finish(throwing: TransportError.connectionFailed(error))
                connection.cancel()
            })
    }

    private func handle(_ state: NWConnection.State) {
        switch state {
        case .ready:
            resumeOpen(with: .success(()))
            receiveNextMessage()
        case .waiting(let error), .failed(let error):
            resumeOpen(with: .failure(TransportError.connectionFailed(error)))
            messageContinuation.finish(throwing: TransportError.connectionFailed(error))
            connection.cancel()
        case .cancelled:
            resumeOpen(with: .failure(CancellationError()))
            messageContinuation.finish(throwing: TransportError.closed)
        default:
            break
        }
    }

    private func resumeOpen(with result: Result<Void, any Error>) {
        let continuation = openContinuation.withLock { continuation in
            defer { continuation = nil }
            return continuation
        }
        continuation?.resume(with: result)
    }

    private func receiveNextMessage() {
        connection.receiveMessage { [weak self] content, context, _, error in
            guard let self else { return }
            if let error {
                messageContinuation.finish(throwing: TransportError.connectionFailed(error))
                connection.cancel()
                return
            }
            let metadata = context?.protocolMetadata(definition: NWProtocolWebSocket.definition) as? NWProtocolWebSocket.Metadata
            switch metadata?.opcode {
            case .text:
                messageContinuation.yield(.text(String(decoding: content ?? Data(), as: UTF8.self)))
            case .binary:
                messageContinuation.yield(.binary(content ?? Data()))
            case .close, nil:
                messageContinuation.finish(throwing: TransportError.closed)
                connection.cancel()
                return
            default:
                break
            }
            receiveNextMessage()
        }
    }
}
