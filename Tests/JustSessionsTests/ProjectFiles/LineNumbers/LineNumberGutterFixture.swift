import AppKit
import SwiftUI
import Testing

@testable import JustSessions

@MainActor
final class LineNumberGutterFixture {
    let window: NSWindow
    private let hostingView: NSHostingView<AnyView>

    init(_ view: some View, width: CGFloat = 400, height: CGFloat = 200) {
        _ = NSApplication.shared
        hostingView = NSHostingView(rootView: AnyView(view.frame(maxWidth: .infinity, maxHeight: .infinity)))
        window = NSWindow(
            contentRect: CGRect(x: -8_000, y: -8_000, width: width, height: height), styleMask: [.borderless], backing: .buffered,
            defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = hostingView
        window.orderFrontRegardless()
    }

    func resize(toWidth width: CGFloat) {
        window.setContentSize(CGSize(width: width, height: window.frame.height))
        hostingView.layoutSubtreeIfNeeded()
    }

    func scroll(toY y: CGFloat) throws {
        let scrollView = try #require(scrollView)
        scrollView.contentView.scroll(to: NSPoint(x: scrollView.contentView.bounds.minX, y: y))
        scrollView.reflectScrolledClipView(scrollView.contentView)
    }

    func settle() async throws {
        try await runLayoutForAMoment()
        try await ProjectFilesWaiting.until { self.laidOutCharacterCount == self.textView?.textLength }
        try await runLayoutForAMoment()
    }

    private func runLayoutForAMoment() async throws {
        for _ in 0..<4 {
            hostingView.layoutSubtreeIfNeeded()
            try await Task.sleep(for: .milliseconds(25))
        }
    }

    var laidOutCharacterCount: Int? { textView?.layoutManager?.firstUnlaidCharacterIndex() }

    var scrollView: NSScrollView? { Self.first(NSScrollView.self, in: hostingView) }
    var textView: NSTextView? { scrollView?.documentView as? NSTextView }
    var ruler: LineNumberRulerView? { scrollView?.verticalRulerView as? LineNumberRulerView }

    var rulerWaitsToRedraw: Bool { ruler?.layer?.needsDisplay() ?? false }

    var shownRows: [LineNumberGutterRow] {
        guard let ruler else { return [] }
        return ruler.rows(in: ruler.bounds)
    }

    func rulerColors() throws -> (CGPoint) -> NSColor? {
        let ruler = try #require(ruler)
        let hostingView = hostingView
        let bitmap = try #require(hostingView.bitmapImageRepForCachingDisplay(in: hostingView.bounds))
        hostingView.cacheDisplay(in: hostingView.bounds, to: bitmap)
        let scale = CGFloat(bitmap.pixelsHigh) / hostingView.bounds.height
        return { point in
            let pointInHost = hostingView.convert(point, from: ruler)
            let flippedY = hostingView.isFlipped ? pointInHost.y : hostingView.bounds.height - pointInHost.y
            return bitmap.colorAt(x: Int(pointInHost.x * scale), y: Int(flippedY * scale))?.usingColorSpace(.sRGB)
        }
    }

    func close() { window.close() }

    private static func first<FoundView: NSView>(_ type: FoundView.Type, in view: NSView) -> FoundView? {
        view as? FoundView ?? view.subviews.lazy.compactMap { first(type, in: $0) }.first
    }
}
