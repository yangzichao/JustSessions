import AppKit
import SwiftUI
import SyntaxTint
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

    @Test func codeTakesTheThemesColorsAndTakesThemAgainWhenTheAppearanceChanges() async throws {
        _ = NSApplication.shared
        let theme = ResolvedAppTheme(.justSessions)
        let diff = ProjectFileDiff(
            lines: [.added("let x = 1")], isBinary: false, isTruncated: false,
            lineTextTokens: [[SyntaxToken(kind: .keyword, range: NSRange(location: 0, length: 3))]])
        func diffView(_ colorScheme: ColorScheme) -> some View {
            ProjectFileDiffTextView(diff: diff)
                .environment(\.appTheme, theme)
                .environment(\.colorScheme, colorScheme)
                .frame(width: 400, height: 200)
        }
        let lightColors = ProjectFileDiffColors(theme: theme, isDark: false)
        let darkColors = ProjectFileDiffColors(theme: theme, isDark: true)
        #expect(lightColors.syntax.color(for: .keyword) != darkColors.syntax.color(for: .keyword))
        #expect(lightColors.addedLineSurface != darkColors.addedLineSurface)
        let hostingView = NSHostingView(rootView: diffView(.light))
        let window = NSWindow(
            contentRect: CGRect(x: -8_000, y: -8_000, width: 400, height: 200), styleMask: [.borderless], backing: .buffered,
            defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = hostingView
        defer { window.close() }
        func settle() async throws {
            for _ in 0..<4 {
                hostingView.layoutSubtreeIfNeeded()
                try await Task.sleep(for: .milliseconds(25))
            }
        }
        try await settle()
        let textStorage = try #require(Self.textView(in: hostingView)?.textStorage)
        func keywordColor() -> NSColor? { textStorage.attribute(.foregroundColor, at: 1, effectiveRange: nil) as? NSColor }
        func lineBackground() -> NSColor? {
            textStorage.attribute(ProjectFileDiffLineBackground.attributeKey, at: 0, effectiveRange: nil) as? NSColor
        }

        #expect(textStorage.string == "+let x = 1\n")
        #expect(keywordColor() == lightColors.syntax.color(for: .keyword))
        #expect(lineBackground() == lightColors.addedLineSurface)

        hostingView.rootView = diffView(.dark)
        try await settle()
        #expect(keywordColor() == darkColors.syntax.color(for: .keyword))
        #expect(lineBackground() == darkColors.addedLineSurface)
    }

    private static func textView(in view: NSView) -> NSTextView? {
        if let textView = view as? NSTextView { return textView }
        return view.subviews.lazy.compactMap(textView(in:)).first
    }
}
