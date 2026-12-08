import CryptoKit
import Foundation
import JustSessionsPhoneProtocol
import Network

final class PhoneAccessConnection: @unchecked Sendable {
    static let identificationTimeout: TimeInterval = 10
    static let maximumMessageByteCount = 1 << 20

    private enum State {
        case awaitingHandshake
        case open(SecureChannelSession)
        case closed
    }

    private let connection: NWConnection
    private let macKey: Curve25519.KeyAgreement.PrivateKey
    private let queue: DispatchQueue
    private var state = State.awaitingHandshake
    private var isAuthenticated = false
    private var phoneHasIdentifiedItself = false

    var onMessage: (@Sendable (PhoneClientMessage) -> Void)?
    private var onTerminalInput: (@Sendable (Data) -> Void)?
    var onClose: (@Sendable () -> Void)?

    init(connection: NWConnection, macKey: Curve25519.KeyAgreement.PrivateKey, queue: DispatchQueue) {
        self.connection = connection
        self.macKey = macKey
        self.queue = queue
    }

    func start() {
        connection.stateUpdateHandler = { [weak self] state in
            switch state {
            case .failed, .cancelled: self?.closeOnQueue()
            default: break
            }
        }
        connection.start(queue: queue)
        receiveNext()
        queue.asyncAfter(deadline: .now() + Self.identificationTimeout) { [weak self] in
            guard let self, !self.phoneHasIdentifiedItself else { return }
            self.closeOnQueue()
        }
    }

    func setTerminalInputHandler(_ handler: (@Sendable (Data) -> Void)?) {
        queue.async { self.onTerminalInput = handler }
    }

    func markAuthenticated() {
        queue.async { self.isAuthenticated = true }
    }

    func send(_ message: PhoneServerMessage) {
        guard let payload = try? PhoneProtocolCoding.makeEncoder().encode(message) else { return }
        sendFrame(SecureFrame(kind: .message, payload: payload))
    }

    func sendTerminalBytes(_ bytes: Data) {
        sendFrame(SecureFrame(kind: .terminalBytes, payload: bytes))
    }

    func close() {
        queue.async { self.closeOnQueue() }
    }

    private func sendFrame(_ frame: SecureFrame) {
        queue.async {
            guard case .open(var session) = self.state, let sealed = try? session.seal(frame) else { return }
            self.state = .open(session)
            self.sendWebSocket(sealed, opcode: .binary)
        }
    }

    private func sendWebSocket(_ data: Data, opcode: NWProtocolWebSocket.Opcode) {
        let metadata = NWProtocolWebSocket.Metadata(opcode: opcode)
        let context = NWConnection.ContentContext(identifier: "message", metadata: [metadata])
        connection.send(content: data, contentContext: context, isComplete: true, completion: .idempotent)
    }

    private func receiveNext() {
        connection.receiveMessage { [weak self] content, context, _, error in
            guard let self else { return }
            if error != nil {
                self.closeOnQueue()
                return
            }
            let opcode = (context?.protocolMetadata(definition: NWProtocolWebSocket.definition) as? NWProtocolWebSocket.Metadata)?.opcode
            if let content, content.count <= Self.maximumMessageByteCount, let opcode {
                self.handle(content, opcode: opcode)
            } else if opcode == .close {
                self.closeOnQueue()
                return
            }
            if case .closed = self.state { return }
            self.receiveNext()
        }
    }

    private func handle(_ content: Data, opcode: NWProtocolWebSocket.Opcode) {
        switch (state, opcode) {
        case (.awaitingHandshake, .text):
            respondToHandshake(content)
        case (.open(var session), .binary):
            guard let frame = try? session.open(content) else {
                closeOnQueue()
                return
            }
            state = .open(session)
            deliver(frame)
        default:
            closeOnQueue()
        }
    }

    private func respondToHandshake(_ content: Data) {
        guard let clientHello = try? JSONDecoder().decode(SecureChannelClientHello.self, from: content),
            let (serverHello, session) = try? SecureChannelServerHandshake.respond(to: clientHello, macKey: macKey),
            let reply = try? JSONEncoder().encode(serverHello)
        else {
            closeOnQueue()
            return
        }
        sendWebSocket(reply, opcode: .text)
        state = .open(session)
    }

    private func deliver(_ frame: SecureFrame) {
        switch frame.kind {
        case .message:
            guard let message = try? PhoneProtocolCoding.makeDecoder().decode(PhoneClientMessage.self, from: frame.payload) else {
                closeOnQueue()
                return
            }
            switch message {
            case .hello, .pair: phoneHasIdentifiedItself = true
            default: break
            }
            onMessage?(message)
        case .terminalBytes:
            guard isAuthenticated else { return }
            onTerminalInput?(frame.payload)
        }
    }

    private func closeOnQueue() {
        if case .closed = state { return }
        state = .closed
        connection.cancel()
        let onClose = onClose
        self.onMessage = nil
        self.onTerminalInput = nil
        self.onClose = nil
        onClose?()
    }
}
