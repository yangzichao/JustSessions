import AppKit
import Testing

@testable import JustSessions

@MainActor
struct TextScrollPlaceTests {
    private static func text(lineCount: Int, prefix: String = "line") -> String {
        (0..<lineCount).map { "\(prefix) \($0) with words enough to wrap once the panel is narrower than it was before" }
            .joined(separator: "\n")
    }

    private func firstLineInSight(_ fixture: FilePreviewWindowFixture) throws -> String {
        let scrollView = try fixture.scrollView()
        let textView = try #require(scrollView.documentView as? NSTextView)
        let layoutManager = try #require(textView.layoutManager)
        let textContainer = try #require(textView.textContainer)
        let top = scrollView.contentView.bounds.minY - textView.textContainerOrigin.y
        let glyphIndex = layoutManager.glyphIndex(for: NSPoint(x: 0, y: max(0, top)), in: textContainer)
        let text = textView.string as NSString
        return text.substring(with: text.lineRange(for: NSRange(location: layoutManager.characterIndexForGlyph(at: glyphIndex), length: 0)))
    }

    @Test func textReturnsToTheLineItWasReadAtFromItsFirstLayoutOn() async throws {
        let fixture = try await FilePreviewWindowFixture(.text(Self.text(lineCount: 3_000), isTruncated: false))
        defer { fixture.close() }
        fixture.show()
        try await fixture.settle()
        try fixture.scroll(toY: 20_000)
        try await fixture.settle()
        let line = try firstLineInSight(fixture)
        #expect(!line.hasPrefix("line 0 "))

        fixture.show()
        #expect(try firstLineInSight(fixture) == line)
        try await fixture.settle()
        #expect(try firstLineInSight(fixture) == line)
    }

    @Test func textReturnsToItsLineInAPanelOfAnotherWidth() async throws {
        let fixture = try await FilePreviewWindowFixture(.text(Self.text(lineCount: 1_000), isTruncated: false))
        defer { fixture.close() }
        fixture.show()
        try await fixture.settle()
        try fixture.scroll(toY: 9_000)
        try await fixture.settle()
        let line = try firstLineInSight(fixture)
        fixture.hide()

        fixture.resize(toWidth: 900)
        fixture.show()
        try await fixture.settle()

        #expect(try firstLineInSight(fixture) == line)
    }

    @Test func aFileThatChangesOnDiskStaysAtTheLineBeingRead() async throws {
        let fixture = try await FilePreviewWindowFixture(.text(Self.text(lineCount: 1_000), isTruncated: false))
        defer { fixture.close() }
        fixture.show()
        try await fixture.settle()
        try fixture.scroll(toY: 9_000)
        try await fixture.settle()
        let line = try firstLineInSight(fixture)

        try await fixture.change(to: .text(Self.text(lineCount: 1_001), isTruncated: false))

        #expect(try firstLineInSight(fixture) == line)
    }
}
