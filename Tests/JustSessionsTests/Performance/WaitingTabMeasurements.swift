import AppKit
import Darwin
import Foundation
import Testing

@testable import JustSessions

@MainActor
@Suite(.serialized)
struct WaitingTabMeasurements {
    private static let tabCount = 20

    @Test func reopenedTabsNobodyHasShownYet() async throws {
        guard ProcessInfo.processInfo.environment["JUSTSESSIONS_PERF"] != nil else { return }
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1_400, height: 900), styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let content = NSView(frame: NSRect(x: 0, y: 0, width: 1_400, height: 900))
        window.contentView = content
        window.orderFront(nil)
        defer { window.close() }

        // The first Ghostty tab of a process also pays for Ghostty's own setup.
        let shownTab = makeTab(startsOnceShown: false)
        embed(shownTab, in: content, isShown: true)
        shownTab.startIfNeeded()
        defer { shownTab.close() }
        try await Task.sleep(for: .seconds(2))

        let before = ProcessUse.now()
        let clock = ContinuousClock()
        let start = clock.now
        let waitingTabs = (0..<Self.tabCount).map { _ in makeTab(startsOnceShown: true) }
        let insetViews = waitingTabs.map { embed($0, in: content, isShown: false) }
        let adding = clock.now - start
        try await Task.sleep(for: .seconds(3))
        let after = ProcessUse.now()

        let scenario = "WaitingTabs, \(Self.tabCount) Ghostty tabs"
        perfReport(scenario, "adding them to the window, main thread", adding)
        perfReport(scenario, "footprint added", String(format: "%.1f MB", Double(after.footprint - before.footprint) / 1_048_576))
        perfReport(scenario, "threads added", after.threadCount - before.threadCount)

        var firstShows: [Duration] = []
        for (tab, insetView) in zip(waitingTabs, insetViews).prefix(9) {
            let start = clock.now
            insetView.isShown = true
            tab.startNowThatItIsShown()
            firstShows.append(clock.now - start)
            try await Task.sleep(for: .milliseconds(200))
            insetView.isShown = false
        }
        perfReport(scenario, "showing one for the first time, main thread, median", firstShows.sorted()[firstShows.count / 2])
        for tab in waitingTabs { tab.close() }
    }

    private func makeTab(startsOnceShown: Bool) -> TerminalSession {
        TerminalSession(
            engine: .ghostty,
            conversation: nil,
            provider: .claude,
            projectPath: NSTemporaryDirectory(),
            action: .resume,
            displayTitle: "Session",
            command: NativeCLICommand(
                executablePath: "/bin/cat", arguments: [], workingDirectory: NSTemporaryDirectory(), environment: ["TERM=xterm-256color"]),
            startsOnceShown: startsOnceShown
        )
    }

    @discardableResult
    private func embed(_ tab: TerminalSession, in content: NSView, isShown: Bool) -> TerminalInsetView {
        let insetView = TerminalInsetView(terminalView: tab.terminalView)
        insetView.isShown = isShown
        insetView.frame = content.bounds
        content.addSubview(insetView)
        return insetView
    }
}

private struct ProcessUse {
    let footprint: Int64
    let threadCount: Int

    static func now() -> ProcessUse {
        var usage = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let result = withUnsafeMutablePointer(to: &usage) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        var threads: thread_act_array_t?
        var threadCount: mach_msg_type_number_t = 0
        if task_threads(mach_task_self_, &threads, &threadCount) == KERN_SUCCESS, let threads {
            for index in 0..<Int(threadCount) { mach_port_deallocate(mach_task_self_, threads[index]) }
            vm_deallocate(
                mach_task_self_, vm_address_t(UInt(bitPattern: threads)), vm_size_t(Int(threadCount) * MemoryLayout<thread_act_t>.stride))
        }
        return ProcessUse(footprint: result == KERN_SUCCESS ? Int64(usage.phys_footprint) : 0, threadCount: Int(threadCount))
    }
}
