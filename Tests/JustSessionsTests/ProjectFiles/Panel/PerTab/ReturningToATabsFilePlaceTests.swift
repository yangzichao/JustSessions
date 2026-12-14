import AppKit
import SwiftUI
import Testing

@testable import JustSessions

@MainActor
struct ReturningToATabsFilePlaceTests {
    private typealias Setup = ProjectFilesPanelsSetup
    private static let panelSize = CGSize(width: 570, height: 800)

    @Test func wrappedTextBesideTheFileListReturnsToTheSamePoint() async throws {
        let setup = Setup()
        let firstTab = UUID()
        setup.textByPath.update {
            $0["/work/app/notes.txt"] = (0..<3_000).map {
                "    let value\($0) = compute(\($0), named: \"a fairly long argument that wraps\")"
            }
            .joined(separator: "\n")
        }
        setup.select(firstTab, in: Setup.app)
        try await setup.open("notes.txt", in: Setup.app)
        let settings = try IsolatedUserDefaults()
        defer { settings.removeSuite() }
        let store = ConversationStore(adapters: [], userDefaults: settings.userDefaults, startsBackgroundPolling: false)
        let hostingView = NSHostingView(
            rootView: FilesPanelOfShownTab(
                store: store, panels: setup.panels, searchText: .constant(""), isExpanded: .constant(false)
            )
            .defaultAppStorage(settings.userDefaults))
        let window = NSWindow(
            contentRect: CGRect(origin: CGPoint(x: -8_000, y: -8_000), size: Self.panelSize), styleMask: [.borderless],
            backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        window.contentView = hostingView
        window.orderFrontRegardless()
        func settle() async throws {
            for _ in 0..<8 {
                hostingView.layoutSubtreeIfNeeded()
                try await Task.sleep(for: .milliseconds(30))
            }
        }
        try await settle()
        for y in [CGFloat(3_000), 3_017, 3_031, 3_049, 12_345] {
            let scrollView = try #require(Self.previewScrollView(in: hostingView))
            scrollView.contentView.scroll(to: NSPoint(x: scrollView.contentView.bounds.minX, y: y))
            scrollView.reflectScrolledClipView(scrollView.contentView)
            try await settle()
            let before = try Self.lineTops(in: hostingView)

            setup.select(UUID(), in: Setup.tools)
            try await settle()
            setup.select(firstTab, in: Setup.app)
            try await settle()

            let after = try Self.lineTops(in: hostingView)
            let line = try #require(before.min { $0.value < $1.value }?.key)
            let topBefore = try #require(before[line])
            let topAfter = try #require(after[line])
            #expect(abs(topAfter - topBefore) <= 1)
        }
    }

    private static func lineTops(in view: NSView) throws -> [Int: CGFloat] {
        let scrollView = try #require(previewScrollView(in: view))
        let ruler = try #require(scrollView.verticalRulerView as? LineNumberRulerView)
        return Dictionary(
            ruler.rows(in: ruler.bounds).filter { !$0.numbers.isEmpty }.map { ($0.lineIndex, $0.frame.minY) },
            uniquingKeysWith: { first, _ in first })
    }

    private static func previewScrollView(in view: NSView) -> NSScrollView? {
        if let scrollView = view as? NSScrollView, scrollView.documentView is NSTextView { return scrollView }
        return view.subviews.lazy.compactMap(previewScrollView(in:)).first
    }
}
