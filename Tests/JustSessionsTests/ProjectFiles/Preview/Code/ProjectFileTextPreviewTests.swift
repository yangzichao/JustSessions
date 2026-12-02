import AppKit
import SwiftUI
import SyntaxTint
import Testing

@testable import JustSessions

@MainActor
struct ProjectFileTextPreviewTests {
    private let theme = ResolvedAppTheme(.justSessions)
    private let keywordAtStart = [SyntaxToken(kind: .keyword, range: NSRange(location: 0, length: 3))]

    private func preview(_ text: String, tokens: [SyntaxToken], colorScheme: ColorScheme) -> some View {
        ProjectFileTextPreview(text: text, tokens: tokens)
            .environment(\.appTheme, theme)
            .environment(\.colorScheme, colorScheme)
            .frame(width: 400, height: 200)
    }

    private func foregroundColor(in textView: NSTextView, at location: Int) -> NSColor? {
        textView.textStorage?.attribute(.foregroundColor, at: location, effectiveRange: nil) as? NSColor
    }

    @Test func codeTakesTheThemesColorsAndTakesThemAgainWhenTheAppearanceChanges() async throws {
        _ = NSApplication.shared
        let lightKeyword = ProjectFileSyntaxColors(theme: theme, isDark: false).color(for: .keyword)
        let darkKeyword = ProjectFileSyntaxColors(theme: theme, isDark: true).color(for: .keyword)
        #expect(lightKeyword != darkKeyword)
        let hostingView = NSHostingView(rootView: preview("let x = 1", tokens: keywordAtStart, colorScheme: .light))
        let window = Self.offscreenWindow(showing: hostingView)
        defer { window.close() }

        try await Self.settle(hostingView)
        let textView = try #require(Self.textView(in: hostingView))
        #expect(textView.string == "let x = 1")
        #expect(foregroundColor(in: textView, at: 0) == lightKeyword)
        #expect(foregroundColor(in: textView, at: 4) == .labelColor)

        hostingView.rootView = preview("let x = 1", tokens: keywordAtStart, colorScheme: .dark)
        try await Self.settle(hostingView)
        #expect(foregroundColor(in: textView, at: 0) == darkKeyword)
        #expect(foregroundColor(in: textView, at: 4) == .labelColor)
    }

    @Test func anotherFileReplacesTheTextAndItsColors() async throws {
        _ = NSApplication.shared
        let hostingView = NSHostingView(rootView: preview("let x = 1", tokens: keywordAtStart, colorScheme: .light))
        let window = Self.offscreenWindow(showing: hostingView)
        defer { window.close() }
        try await Self.settle(hostingView)
        let textView = try #require(Self.textView(in: hostingView))

        hostingView.rootView = preview("plain notes", tokens: [], colorScheme: .light)
        try await Self.settle(hostingView)

        #expect(textView.string == "plain notes")
        #expect(foregroundColor(in: textView, at: 0) == .labelColor)
    }

    private static func offscreenWindow(showing view: NSView) -> NSWindow {
        let window = NSWindow(
            contentRect: CGRect(x: -8_000, y: -8_000, width: 400, height: 200), styleMask: [.borderless], backing: .buffered,
            defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = view
        return window
    }

    private static func settle(_ view: NSView) async throws {
        for _ in 0..<4 {
            view.layoutSubtreeIfNeeded()
            try await Task.sleep(for: .milliseconds(25))
        }
    }

    private static func textView(in view: NSView) -> NSTextView? {
        if let textView = view as? NSTextView { return textView }
        return view.subviews.lazy.compactMap(textView(in:)).first
    }
}
