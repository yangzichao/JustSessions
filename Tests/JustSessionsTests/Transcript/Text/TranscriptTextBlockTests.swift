import AppKit
import SwiftUI
import Testing

@testable import JustSessions

@MainActor
struct TranscriptTextBlockTests {
    @Test(arguments: [("", false), ("absent", false), ("needle", true)])
    func drawsHighlightsOnlyForAMatch(query: String, isHighlighted: Bool) throws {
        _ = NSApplication.shared
        let hostingView = NSHostingView(
            rootView: TranscriptTextBlock(source: AttributedString("Find the needle here"), style: TranscriptTextStyle(fontSize: 13))
                .environment(\.transcriptSearchContext, TranscriptSearchContext(query: query)))
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 120), styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = hostingView
        hostingView.layoutSubtreeIfNeeded()
        defer { window.close() }

        let textView = try #require(Self.textView(in: hostingView))
        let needle = (textView.string as NSString).range(of: "needle")
        #expect(textView.string == "Find the needle here")
        #expect((textView.textStorage?.attribute(.backgroundColor, at: needle.location, effectiveRange: nil) != nil) == isHighlighted)
    }

    @Test func blocksWrapAgainWithoutOverlappingWhenTheColumnNarrows() async throws {
        _ = NSApplication.shared
        let column = ColumnWidth()
        let hostingView = NSHostingView(rootView: ThreeBlocks(column: column))
        let window = NSWindow(
            contentRect: NSRect(x: -8_000, y: -8_000, width: 800, height: 600), styleMask: [.borderless], backing: .buffered,
            defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = hostingView
        defer { window.close() }
        try await Self.settle(hostingView)
        column.width = 300
        try await Self.settle(hostingView)

        let textViews = Self.textViews(in: hostingView).sorted { $0.convert($0.bounds, to: nil).maxY > $1.convert($1.bounds, to: nil).maxY }
        #expect(textViews.count == 3)
        for textView in textViews {
            let textContainer = try #require(textView.textContainer)
            let usedHeight = try #require(textView.layoutManager).usedRect(for: textContainer).height
            #expect(textContainer.size.width == 300)
            #expect(textView.frame.height >= usedHeight)
        }
        for (upper, lower) in zip(textViews, textViews.dropFirst()) {
            #expect(upper.convert(upper.bounds, to: nil).minY >= lower.convert(lower.bounds, to: nil).maxY)
        }
    }

    @MainActor @Observable final class ColumnWidth {
        var width: CGFloat = 700
    }

    private struct ThreeBlocks: View {
        let column: ColumnWidth

        var body: some View {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(0..<3) { index in
                    TranscriptTextBlock(
                        source: AttributedString(String(repeating: "word\(index) ", count: 60)), segmentIndex: index,
                        style: TranscriptTextStyle(fontSize: 13))
                }
            }
            .frame(width: column.width, alignment: .leading)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    private static func settle(_ hostingView: NSView) async throws {
        for _ in 0..<4 {
            hostingView.layoutSubtreeIfNeeded()
            try await Task.sleep(for: .milliseconds(25))
        }
    }

    private static func textViews(in view: NSView) -> [TranscriptTextView] {
        if let textView = view as? TranscriptTextView { return [textView] }
        return view.subviews.flatMap(textViews(in:))
    }

    static func textView(in view: NSView) -> TranscriptTextView? {
        if let textView = view as? TranscriptTextView { return textView }
        return view.subviews.lazy.compactMap(textView(in:)).first
    }
}
