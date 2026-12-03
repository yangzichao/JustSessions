import AppKit
import SwiftUI
import Testing

@testable import JustSessions

@MainActor
@Suite(.serialized)
struct TerminalFindFieldTests {
    @MainActor
    private final class Fixture {
        let finder = TerminalFinderStandIn()
        let findState: TerminalFindState
        let window: NSWindow
        private let hostingView: NSHostingView<AnyView>
        private let locale: Locale

        init(query: String = "", locale: Locale = Locale(identifier: "en"), theme: ResolvedAppTheme = ResolvedAppTheme(.justSessions)) {
            _ = NSApplication.shared
            self.locale = locale
            findState = TerminalFindState(finder: finder)
            findState.query = query
            findState.show()
            hostingView = NSHostingView(rootView: Self.bar(findState: findState, locale: locale, theme: theme))
            window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 500, height: 80), styleMask: [.titled], backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.contentView = hostingView
            window.orderFrontRegardless()
        }

        func showTheBar(in theme: ResolvedAppTheme) {
            hostingView.rootView = Self.bar(findState: findState, locale: locale, theme: theme)
            hostingView.layoutSubtreeIfNeeded()
        }

        private static func bar(findState: TerminalFindState, locale: Locale, theme: ResolvedAppTheme) -> AnyView {
            AnyView(
                TerminalFindBar(findState: findState)
                    .environment(\.locale, locale)
                    .environment(\.appTheme, theme)
                    .environment(\.colorScheme, .dark))
        }

        var field: TerminalFindTextField? { Self.field(in: window.contentView!) }

        var fieldEditor: NSTextView? {
            guard let fieldEditor = window.firstResponder as? NSTextView, fieldEditor === field?.currentEditor() else { return nil }
            return fieldEditor
        }

        func waitForTheKeyboard() async throws {
            try await expectEventually { fieldEditor != nil && findState.isFieldFocused }
        }

        private static func field(in view: NSView) -> TerminalFindTextField? {
            view as? TerminalFindTextField ?? view.subviews.lazy.compactMap { field(in: $0) }.first
        }
    }

    @Test func typingSearchesAndTextStillBeingComposedWaitsUntilItIsCommitted() async throws {
        let fixture = Fixture()
        defer { fixture.window.close() }
        try await fixture.waitForTheKeyboard()
        let fieldEditor = try #require(fixture.fieldEditor)

        fieldEditor.insertText("ab", replacementRange: NSRange(location: NSNotFound, length: 0))
        #expect(fixture.findState.query == "ab")

        fieldEditor.setMarkedText(
            "ni", selectedRange: NSRange(location: 2, length: 0), replacementRange: NSRange(location: NSNotFound, length: 0))
        #expect(fixture.findState.query == "ab")

        fieldEditor.insertText("你", replacementRange: NSRange(location: NSNotFound, length: 0))
        #expect(fixture.findState.query == "ab你")
        #expect(fixture.finder.calls.last == .find("ab你"))
    }

    @Test func aRedrawWhileTextIsBeingComposedKeepsIt() async throws {
        let fixture = Fixture()
        defer { fixture.window.close() }
        try await fixture.waitForTheKeyboard()
        let fieldEditor = try #require(fixture.fieldEditor)
        fieldEditor.insertText("ab", replacementRange: NSRange(location: NSNotFound, length: 0))
        fieldEditor.setMarkedText(
            "ni", selectedRange: NSRange(location: 2, length: 0), replacementRange: NSRange(location: NSNotFound, length: 0))

        fixture.showTheBar(in: ResolvedAppTheme(.tokyoNight))

        #expect(fieldEditor.hasMarkedText())
        #expect(fieldEditor.string == "abni")
        #expect(fixture.findState.query == "ab")
    }

    @Test func theBarOpensWithTheTextOfTheLastSearch() async throws {
        let fixture = Fixture(query: "kept")
        defer { fixture.window.close() }
        try await fixture.waitForTheKeyboard()

        #expect(fixture.field?.stringValue == "kept")
    }

    @Test func showingTheBarWhileItsFieldHasTheKeyboardLeavesTheInsertionPointWhereItIs() async throws {
        let fixture = Fixture()
        defer { fixture.window.close() }
        try await fixture.waitForTheKeyboard()
        let fieldEditor = try #require(fixture.fieldEditor)
        fieldEditor.insertText("needle", replacementRange: NSRange(location: NSNotFound, length: 0))

        fixture.findState.show()
        fixture.findState.show()
        for _ in 0..<5 { await Task.yield() }
        try await Task.sleep(for: .milliseconds(50))

        #expect(fixture.fieldEditor === fieldEditor)
        #expect(fieldEditor.selectedRange() == NSRange(location: 6, length: 0))
        #expect(fixture.findState.isFieldFocused)
    }

    @Test func theFieldTakesTheThemesInkAndTheChosenLanguage() async throws {
        let theme = ResolvedAppTheme(.tokyoNight)
        let fixture = Fixture(locale: Locale(identifier: "zh-Hans"), theme: theme)
        defer { fixture.window.close() }
        try await fixture.waitForTheKeyboard()
        let field = try #require(fixture.field)

        #expect(field.textColor == ThemePalette.ink.nsColor(in: theme, isDark: true))
        #expect(field.placeholderString == "在终端中查找")
        #expect(field.accessibilityLabel() == "在终端中查找")
        #expect(field.font == .systemFont(ofSize: ThemeFont.DefaultPointSize.body * InterfaceScale.factor))
    }
}
