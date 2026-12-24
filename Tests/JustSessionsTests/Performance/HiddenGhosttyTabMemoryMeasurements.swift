import AppKit
import Darwin
import Foundation
import Metal
import Testing

@testable import JustSessions

@MainActor
@Suite(.serialized)
struct HiddenGhosttyTabMemoryMeasurements {
    private static let tabCount = 10

    @Test func memoryOfTabsShownOnceAndHidden() async throws {
        guard ProcessInfo.processInfo.environment["JUSTSESSIONS_PERF"] != nil else { return }
        let device = try #require(MTLCreateSystemDefaultDevice())
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1_400, height: 900), styleMask: [.titled, .resizable], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let content = NSView(frame: NSRect(x: 0, y: 0, width: 1_400, height: 900))
        window.contentView = content
        window.orderFront(nil)
        defer { window.close() }
        func reportOnceSettled(_ moment: String) async throws {
            try await Task.sleep(for: .seconds(5))
            perfReport(
                "HiddenGhosttyTabs, \(Self.tabCount) tabs", moment,
                String(
                    format: "%.1f MB held by Metal, footprint %.1f MB", Double(device.currentAllocatedSize) / 1_048_576,
                    Double(processFootprint()) / 1_048_576))
        }

        let tabs = (0..<Self.tabCount).map { _ in makeTab() }
        defer { for tab in tabs { tab.close() } }
        let insetViews = tabs.map { embedHidden($0, in: content) }
        for (tab, insetView) in zip(tabs, insetViews) {
            for shown in insetViews where shown.isShown { show(shown, false) }
            show(insetView, true)
            tab.startIfNeeded()
            try await Task.sleep(for: .milliseconds(400))
        }
        try await reportOnceSettled("one shown, the others hidden")
        window.setContentSize(NSSize(width: 1_300, height: 850))
        try await reportOnceSettled("after resizing the window")
        for insetView in insetViews where insetView.isShown { show(insetView, false) }
        try await reportOnceSettled("every tab hidden")
    }

    private func embedHidden(_ tab: TerminalSession, in content: NSView) -> TerminalInsetView {
        let insetView = TerminalInsetView(terminalView: tab.terminalView)
        show(insetView, false)
        insetView.frame = content.bounds
        insetView.autoresizingMask = [.width, .height]
        content.addSubview(insetView)
        return insetView
    }

    private func show(_ insetView: TerminalInsetView, _ isShown: Bool) {
        insetView.isShown = isShown
        insetView.alphaValue = isShown ? 1 : 0
    }

    private func makeTab() -> TerminalSession {
        TerminalSession(
            engine: .ghostty,
            conversation: nil,
            provider: .claude,
            projectPath: NSTemporaryDirectory(),
            action: .resume,
            displayTitle: "Session",
            command: NativeCLICommand(
                executablePath: "/bin/cat", arguments: [], workingDirectory: NSTemporaryDirectory(), environment: ["TERM=xterm-256color"])
        )
    }

    private func processFootprint() -> UInt64 {
        var usage = rusage_info_current()
        _ = withUnsafeMutablePointer(to: &usage) {
            $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(getpid(), RUSAGE_INFO_CURRENT, $0) }
        }
        return usage.ri_phys_footprint
    }
}
