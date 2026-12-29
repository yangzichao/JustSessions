import AppKit
import SwiftUI

struct AppWideSheetTerminationPolicy: NSViewRepresentable {
    func makeNSView(context: Context) -> AppWideSheetTerminationPolicyView {
        AppWideSheetTerminationPolicyView()
    }

    func updateNSView(_ view: AppWideSheetTerminationPolicyView, context: Context) {
        view.allowTermination()
    }

    static func dismantleNSView(_ view: AppWideSheetTerminationPolicyView, coordinator: ()) {
        view.restoreTerminationPolicy()
    }
}

final class AppWideSheetTerminationPolicyView: NSView {
    private weak var configuredWindow: NSWindow?
    private var previousPreventsTermination = true

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        allowTermination()
    }

    func allowTermination() {
        if configuredWindow !== window {
            restoreTerminationPolicy()
            configuredWindow = window
            previousPreventsTermination = window?.preventsApplicationTerminationWhenModal ?? true
        }
        window?.preventsApplicationTerminationWhenModal = false
    }

    func restoreTerminationPolicy() {
        configuredWindow?.preventsApplicationTerminationWhenModal = previousPreventsTermination
        configuredWindow = nil
    }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}
