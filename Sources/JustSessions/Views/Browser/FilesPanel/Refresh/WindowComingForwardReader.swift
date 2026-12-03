import AppKit
import SwiftUI

struct WindowComingForwardReader: NSViewRepresentable {
    var notificationCenter: NotificationCenter = .default
    let onComeForward: @MainActor () -> Void

    func makeNSView(context: Context) -> ReportingView {
        let view = ReportingView(notificationCenter: notificationCenter)
        view.onComeForward = onComeForward
        return view
    }

    func updateNSView(_ view: ReportingView, context: Context) {
        view.onComeForward = onComeForward
    }

    final class ReportingView: NSView {
        var onComeForward: (@MainActor () -> Void)?
        private let notificationCenter: NotificationCenter

        init(notificationCenter: NotificationCenter) {
            self.notificationCenter = notificationCenter
            super.init(frame: .zero)
            notificationCenter.addObserver(
                self, selector: #selector(appBecameActive), name: NSApplication.didBecomeActiveNotification, object: nil)
        }

        required init?(coder: NSCoder) { nil }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            notificationCenter.removeObserver(self, name: NSWindow.didBecomeKeyNotification, object: nil)
            guard let window else { return }
            notificationCenter.addObserver(
                self, selector: #selector(windowBecameKey), name: NSWindow.didBecomeKeyNotification, object: window)
        }

        @objc private func windowBecameKey(_: Notification) {
            onComeForward?()
        }

        @objc private func appBecameActive(_: Notification) {
            guard window?.isKeyWindow == true else { return }
            onComeForward?()
        }

        override func hitTest(_ point: NSPoint) -> NSView? { nil }
    }
}
