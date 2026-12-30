import AppKit
import SwiftUI

@MainActor
final class JumpPalettePresenter {
    static let shared = JumpPalettePresenter()

    private var panel: JumpPalettePanel?
    private var pressMonitor: Any?

    func show(_ items: JumpPaletteItems, over window: NSWindow, onChoose: @escaping (JumpPaletteChoice) -> Void) {
        close()
        let panel = JumpPalettePanel(contentRect: Self.frame(over: window))
        let model = JumpPaletteModel(
            items: items,
            onChoose: { [weak self] choice in
                self?.close()
                onChoose(choice)
            },
            onClose: { [weak self] in self?.close() }
        )
        panel.onCommandReturn = { model.chooseHighlighted(resumingSession: true) }
        panel.onClose = { [weak self] in self?.close() }
        let view = JumpPaletteView(model: model, onResize: { [weak panel] in DispatchQueue.main.async { panel?.invalidateShadow() } })
            .appTheme(from: .shared)
            .appLanguage(from: .shared)
        panel.contentView = NSHostingView(rootView: view)
        panel.contentView?.layoutSubtreeIfNeeded()
        self.panel = panel
        window.addChildWindow(panel, ordered: .above)
        panel.makeKeyAndOrderFront(nil)
        closeOnPressOutside(panel)
    }

    /// A right-click or ⌘-click in the window below leaves the panel key, so losing the keyboard isn't enough to notice it.
    private func closeOnPressOutside(_ panel: JumpPalettePanel) {
        pressMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]) {
            [weak self, weak panel] event in
            MainActor.assumeIsolated {
                if event.window !== panel { self?.close() }
            }
            return event
        }
    }

    private func close() {
        guard let panel else { return }
        self.panel = nil
        if let pressMonitor { NSEvent.removeMonitor(pressMonitor) }
        pressMonitor = nil
        let hadKeyboard = panel.isKeyWindow
        let window = panel.parent
        window?.removeChildWindow(panel)
        panel.orderOut(nil)
        if hadKeyboard { window?.makeKey() }
    }

    private static func frame(over window: NSWindow) -> NSRect {
        let size = NSSize(
            width: min(JumpPaletteMetrics.width, window.frame.width - 2 * JumpPaletteMetrics.leastMarginInWindow),
            height: JumpPaletteMetrics.height)
        return NSRect(
            origin: NSPoint(
                x: (window.frame.midX - size.width / 2).rounded(),
                y: window.frame.maxY - JumpPaletteMetrics.distanceFromWindowTop - size.height),
            size: size)
    }
}
