import AppKit
import Darwin
import Testing

@testable import JustSessions

@MainActor
@Suite(.serialized)
struct PointerMoveMeasurements {
    private static let tabCount = 24
    private static let moveCount = 200

    enum Region: String, CaseIterable {
        case sidebar
        case tabBar = "tab bar"
        case terminal
    }

    @Test(arguments: [300, 2_000])
    func movingThePointer(sessionCount: Int) async throws {
        guard SidebarInteractionMeasurements.isEnabled else { return }
        let harness = try await SidebarPerfHarness(sessionCount: sessionCount)
        defer { harness.close() }
        for index in 0..<Self.tabCount { harness.openWaitingTab(for: harness.conversations[index]) }
        for isEveryProjectExpanded in [false, true] {
            harness.controls.searchText = isEveryProjectExpanded ? SidebarPerfHarness.projectFolderPrefix : ""
            try await harness.settle()
            for region in Region.allCases {
                let moves = try await harness.instructionsOfPointerMoves(over: region, count: Self.moveCount).sorted()
                let projects = isEveryProjectExpanded ? "expanded" : "collapsed"
                let scenario = "PointerMove N=\(sessionCount), \(Self.tabCount) tabs, projects \(projects)"
                for (name, move) in [("median", moves[moves.count / 2]), ("p90", moves[moves.count * 9 / 10])] {
                    perfReport(scenario, "over the \(region.rawValue), \(name)", String(format: "%.2f million instructions", move))
                }
            }
        }
    }
}

extension SidebarPerfHarness {
    func openWaitingTab(for conversation: Conversation) {
        store.openTerminal(
            TerminalSession(
                engine: .swiftTerm,
                conversation: conversation,
                provider: conversation.provider,
                projectPath: conversation.projectPath,
                action: .resume,
                displayTitle: conversation.suggestedTitle,
                command: NativeCLICommand(
                    executablePath: "/usr/bin/true", arguments: [], workingDirectory: conversation.projectPath, environment: []),
                startsOnceShown: true
            ))
    }

    /// In millions, for each move. Sends it to the views whose tracking areas follow the pointer, as AppKit does for the key window; a test
    /// process never has one.
    func instructionsOfPointerMoves(over region: PointerMoveMeasurements.Region, count: Int) async throws -> [Double] {
        let content = try #require(window.contentView).bounds.size
        func location(ofMove move: Int) -> CGPoint {
            let step = CGFloat(move % 100)
            return switch region {
            case .sidebar: CGPoint(x: 60 + step, y: content.height * 0.7 - step * 4)
            case .tabBar: CGPoint(x: 400 + step * 6, y: content.height - 18)
            case .terminal: CGPoint(x: 600 + step * 5, y: content.height * 0.7 - step * 4)
            }
        }
        let followers = hostedViews.flatMap { view in
            view.trackingAreas.filter { $0.options.isSuperset(of: [.mouseEnteredAndExited, .mouseMoved]) }.map { (view, $0) }
        }
        func isUnderPointer(_ view: NSView, _ area: NSTrackingArea, _ location: CGPoint) -> Bool {
            (area.options.contains(.inVisibleRect) ? view.visibleRect : area.rect).contains(view.convert(location, from: nil))
        }
        for (view, area) in followers where isUnderPointer(view, area, location(ofMove: 0)) {
            try enter(area, at: location(ofMove: 0))
        }
        var millionInstructions: [Double] = []
        for move in 0..<count {
            let location = location(ofMove: move)
            let event = try #require(
                NSEvent.mouseEvent(
                    with: .mouseMoved, location: location, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                    windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 0, pressure: 0))
            let receivers = followers.filter { isUnderPointer($0.0, $0.1, location) }.compactMap { $0.1.owner as? NSResponder }
            let start = ProcessInstructions.count()
            for receiver in receivers { receiver.mouseMoved(with: event) }
            millionInstructions.append(Double(ProcessInstructions.count() - start) / 1e6)
            try await Task.sleep(for: .milliseconds(1))
        }
        return millionInstructions
    }

    /// SwiftUI follows the pointer only once it has entered the hosting view, and knows its own area by the number.
    private func enter(_ area: NSTrackingArea, at location: CGPoint) throws {
        let event = try #require(
            NSEvent.enterExitEvent(
                with: .mouseEntered, location: location, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber, context: nil, eventNumber: 0,
                trackingNumber: Int(bitPattern: Unmanaged.passUnretained(area).toOpaque()), userData: nil))
        (area.owner as? NSResponder)?.mouseEntered(with: event)
    }
}

/// Unlike CPU time, the same work counts the same on a fast and a slow core and at any clock speed.
enum ProcessInstructions {
    static func count() -> UInt64 {
        var usage = rusage_info_current()
        _ = withUnsafeMutablePointer(to: &usage) {
            $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(getpid(), RUSAGE_INFO_CURRENT, $0) }
        }
        return usage.ri_instructions
    }
}
