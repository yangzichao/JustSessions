import AppKit
import SwiftUI
import Testing

@testable import JustSessions

@MainActor
struct ProjectFileDiffTextViewTests {
    @Test func addedAndRemovedLinesAreTintedAcrossTheWholeWidth() async throws {
        _ = NSApplication.shared
        let diff = ProjectFileDiff(lines: [.added("x"), .removed("y"), .context("z")], isBinary: false, isTruncated: false)
        let hostingView = NSHostingView(rootView: ProjectFileDiffTextView(diff: diff).frame(width: 400, height: 200))
        let window = NSWindow(
            contentRect: CGRect(x: -8_000, y: -8_000, width: 400, height: 200), styleMask: [.borderless], backing: .buffered,
            defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = hostingView
        defer { window.close() }
        for _ in 0..<4 {
            hostingView.layoutSubtreeIfNeeded()
            try await Task.sleep(for: .milliseconds(25))
        }
        let textView = try #require(Self.textView(in: hostingView))
        let layoutManager = try #require(textView.layoutManager)
        func middleOfLine(_ lineIndex: Int) -> CGFloat {
            let glyphIndex = layoutManager.glyphIndexForCharacter(at: lineIndex * 3)
            let lineRect = layoutManager.lineFragmentRect(forGlyphAt: glyphIndex, effectiveRange: nil)
            let pointInTextView = CGPoint(x: 0, y: lineRect.midY + textView.textContainerOrigin.y)
            return hostingView.convert(pointInTextView, from: textView).y
        }
        let bitmap = try #require(hostingView.bitmapImageRepForCachingDisplay(in: hostingView.bounds))
        hostingView.cacheDisplay(in: hostingView.bounds, to: bitmap)
        func color(atY y: CGFloat) throws -> NSColor {
            let flippedY = hostingView.isFlipped ? y : hostingView.bounds.height - y
            let scale = CGFloat(bitmap.pixelsHigh) / hostingView.bounds.height
            return try #require(bitmap.colorAt(x: Int(390 * scale), y: Int(flippedY * scale))?.usingColorSpace(.sRGB))
        }

        let added = try color(atY: middleOfLine(0))
        let removed = try color(atY: middleOfLine(1))
        let context = try color(atY: middleOfLine(2))

        #expect(added.greenComponent > added.redComponent + 0.05)
        #expect(removed.redComponent > removed.greenComponent + 0.05)
        #expect(context.alphaComponent < 0.05)
    }

    private static func textView(in view: NSView) -> NSTextView? {
        if let textView = view as? NSTextView { return textView }
        return view.subviews.lazy.compactMap(textView(in:)).first
    }
}
