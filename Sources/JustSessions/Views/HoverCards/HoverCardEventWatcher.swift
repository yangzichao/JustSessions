import AppKit
import SwiftUI

@MainActor
protocol HoverCardEventHandling: AnyObject {
    func mouseDown()
    func mouseUp()
    func dismiss()
    func reset()
}

struct HoverCardEventWatcher: NSViewRepresentable {
    let handler: any HoverCardEventHandling

    func makeNSView(context: Context) -> HoverCardEventWatcherView {
        HoverCardEventWatcherView()
    }

    func updateNSView(_ view: HoverCardEventWatcherView, context: Context) {
        view.handler = handler
    }

    static func dismantleNSView(_ view: HoverCardEventWatcherView, coordinator: ()) {
        view.stopWatching()
    }
}

final class HoverCardEventWatcherView: NSView {
    weak var handler: (any HoverCardEventHandling)?
    private var eventMonitor: Any?
    private var resignActiveObserver: NSObjectProtocol?

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        stopWatching()
        guard window != nil else { return }
        eventMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.leftMouseDown, .leftMouseUp, .rightMouseDown, .otherMouseDown, .keyDown, .scrollWheel]
        ) { [weak self] event in
            self?.report(event)
            return event
        }
        resignActiveObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didResignActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.handler?.reset() }
        }
    }

    func stopWatching() {
        if let eventMonitor { NSEvent.removeMonitor(eventMonitor) }
        eventMonitor = nil
        if let resignActiveObserver { NotificationCenter.default.removeObserver(resignActiveObserver) }
        resignActiveObserver = nil
    }

    private func report(_ event: NSEvent) {
        switch event.type {
        case .leftMouseDown: handler?.mouseDown()
        case .leftMouseUp: handler?.mouseUp()
        default: handler?.dismiss()
        }
    }
}
