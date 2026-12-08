import JustSessionsPhoneProtocol
import Network
import SwiftTerm
import SwiftUI

struct RemoteTerminalView: UIViewRepresentable {
    let endpoint: NWEndpoint
    let macPublicKey: Data
    let hello: PhoneHello
    let sessionID: String
    let allowsTyping: Bool
    let onStatusChange: (TerminalAttachStatus) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(endpoint: endpoint, macPublicKey: macPublicKey, hello: hello, sessionID: sessionID)
    }

    func makeUIView(context: Context) -> ZoomableTerminalView {
        let zoomableView = ZoomableTerminalView()
        let coordinator = context.coordinator
        zoomableView.terminalView.terminalDelegate = coordinator
        zoomableView.onNaturalSizeChange = { [weak coordinator] size in coordinator?.naturalSizeChanged(to: size) }
        coordinator.zoomableView = zoomableView
        return zoomableView
    }

    func updateUIView(_ zoomableView: ZoomableTerminalView, context: Context) {
        zoomableView.terminalView.allowsKeyboard = allowsTyping
        context.coordinator.allowsTyping = allowsTyping
        context.coordinator.onStatusChange = onStatusChange
        if !allowsTyping, zoomableView.terminalView.isFirstResponder { _ = zoomableView.terminalView.resignFirstResponder() }
    }

    static func dismantleUIView(_ zoomableView: ZoomableTerminalView, coordinator: Coordinator) {
        coordinator.close()
    }

    @MainActor
    final class Coordinator: NSObject {
        weak var zoomableView: ZoomableTerminalView?
        var allowsTyping = true
        var onStatusChange: ((TerminalAttachStatus) -> Void)?
        private let terminalConnection = SessionTerminalConnection()
        private let endpoint: NWEndpoint
        private let macPublicKey: Data
        private let hello: PhoneHello
        private let sessionID: String
        private var hasStarted = false
        private var hasReportedAttached = false

        init(endpoint: NWEndpoint, macPublicKey: Data, hello: PhoneHello, sessionID: String) {
            self.endpoint = endpoint
            self.macPublicKey = macPublicKey
            self.hello = hello
            self.sessionID = sessionID
            super.init()
            terminalConnection.onEvent = { [weak self] event in self?.handle(event) }
        }

        func naturalSizeChanged(to size: PhoneTerminalSize) {
            if hasStarted {
                terminalConnection.resize(to: size)
            } else {
                hasStarted = true
                terminalConnection.start(endpoint: endpoint, macPublicKey: macPublicKey, hello: hello, sessionID: sessionID, size: size)
            }
        }

        func close() {
            terminalConnection.close()
        }

        private func handle(_ event: SessionTerminalConnection.Event) {
            switch event {
            case .output(let bytes):
                zoomableView?.terminalView.feed(byteArray: [UInt8](bytes)[...])
                reportAttached()
            case .windowSize(let size):
                zoomableView?.apply(remoteSize: size)
                reportAttached()
            case .refused(let refusal):
                onStatusChange?(.unavailable(refusal))
            case .closed:
                onStatusChange?(.disconnected)
            }
        }

        private func reportAttached() {
            guard !hasReportedAttached else { return }
            hasReportedAttached = true
            onStatusChange?(.attached)
        }
    }
}

extension RemoteTerminalView.Coordinator: @preconcurrency TerminalViewDelegate {
    func send(source: TerminalView, data: ArraySlice<UInt8>) {
        guard allowsTyping else { return }
        terminalConnection.send(bytes: Data(data))
    }

    func sizeChanged(source: TerminalView, newCols: Int, newRows: Int) {}
    func setTerminalTitle(source: TerminalView, title: String) {}
    func hostCurrentDirectoryUpdate(source: TerminalView, directory: String?) {}
    func scrolled(source: TerminalView, position: Double) {}
    func requestOpenLink(source: TerminalView, link: String, params: [String: String]) {}
    func rangeChanged(source: TerminalView, startY: Int, endY: Int) {}
    func clipboardCopy(source: TerminalView, content: Data) {
        UIPasteboard.general.string = String(decoding: content, as: UTF8.self)
    }
}
