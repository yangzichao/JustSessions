import Foundation
import JustSessionsPhoneProtocol
import Network

@MainActor
final class SessionTerminalConnection {
    enum Event {
        case output(Data)
        case windowSize(PhoneTerminalSize)
        case refused(PhoneRefusal)
        case closed
    }

    private static let openTimeLimit: Duration = .seconds(10)

    var onEvent: ((Event) -> Void)?
    private var channel: SecureMessageChannel?
    private var readerTask: Task<Void, Never>?

    func start(endpoint: NWEndpoint, macPublicKey: Data, hello: PhoneHello, sessionID: String, size: PhoneTerminalSize) {
        guard readerTask == nil else { return }
        readerTask = Task { [weak self] in
            do {
                let channel = try await withTimeLimit(Self.openTimeLimit) {
                    try await SecureMessageChannel.open(endpoint: endpoint, macPublicKey: macPublicKey)
                }
                guard let self, !Task.isCancelled else {
                    channel.close()
                    return
                }
                self.channel = channel
                try channel.send(.hello(hello))
                try channel.send(.attachTerminal(sessionID: sessionID, size: size))
                for try await frame in channel.frames { handle(frame) }
            } catch {}
            self?.channel = nil
            if !Task.isCancelled { self?.onEvent?(.closed) }
        }
    }

    func send(bytes: Data) {
        try? channel?.send(terminalBytes: bytes)
    }

    func resize(to size: PhoneTerminalSize) {
        try? channel?.send(.resizeTerminal(size))
    }

    func close() {
        readerTask?.cancel()
        readerTask = nil
        channel?.close()
        channel = nil
    }

    private func handle(_ frame: SecureFrame) {
        switch frame.kind {
        case .terminalBytes:
            onEvent?(.output(Data(frame.payload)))
        case .message:
            switch frame.decodedServerMessage() {
            case .terminalSize(let size): onEvent?(.windowSize(size))
            case .refused(let refusal): onEvent?(.refused(refusal))
            default: break
            }
        }
    }
}
