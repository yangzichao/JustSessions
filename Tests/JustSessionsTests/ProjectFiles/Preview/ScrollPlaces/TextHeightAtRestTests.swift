import AppKit
import SwiftUI
import Testing

@testable import JustSessions

@MainActor
@Suite(.serialized)
struct TextHeightAtRestTests {
    private static func lines(_ count: Int) -> [String] {
        (0..<count).map { "let value\($0) = compute(\($0), named: \"a fairly long argument that wraps\")" }
    }

    private static func code(lineCount: Int) -> AnyView {
        AnyView(ProjectFileTextPreview(text: lines(lineCount).joined(separator: "\n")))
    }

    private static func diff(lineCount: Int) -> AnyView {
        AnyView(
            ProjectFileDiffTextView(
                diff: ProjectFileDiff(lines: lines(lineCount).map { .added($0) }, isBinary: false, isTruncated: false)))
    }

    private func expectNothingBelowTheText(_ fixture: LineNumberGutterFixture, _ comment: Comment) throws {
        let textView = try #require(fixture.textView)
        let textContainer = try #require(textView.textContainer)
        let layoutManager = try #require(textView.layoutManager)
        let clipHeight = try #require(fixture.scrollView).contentView.bounds.height
        let textHeight = layoutManager.usedRect(for: textContainer).maxY + 2 * textView.textContainerInset.height
        #expect(abs(textView.frame.height - max(clipHeight, textHeight)) <= 1, comment)
    }

    @Test(arguments: [code(lineCount:), diff(lineCount:)])
    func textThatFitsDoesNotScrollOrShowAScrollBar(_ view: @MainActor (Int) -> AnyView) async throws {
        let fixture = LineNumberGutterFixture(view(4), width: 520, height: 600)
        defer { fixture.close() }
        try await fixture.settle()
        let scrollView = try #require(fixture.scrollView)
        scrollView.scrollerStyle = .legacy

        for width in [CGFloat(520), 400, 700] {
            fixture.resize(toWidth: width)
            try await fixture.settle()
            #expect(try #require(fixture.textView).frame.height == scrollView.contentView.bounds.height, "width \(width)")
            #expect(try #require(scrollView.verticalScroller).isHidden, "width \(width)")
        }
    }

    @Test(arguments: [code(lineCount:), diff(lineCount:)])
    func wideningThePanelAtTheEndOfTheTextLeavesNoSpaceBelowIt(_ view: @MainActor (Int) -> AnyView) async throws {
        let fixture = LineNumberGutterFixture(view(200), width: 300, height: 600)
        defer { fixture.close() }
        try await fixture.settle()
        try fixture.scroll(toY: try #require(fixture.textView).frame.height - 600)
        try await fixture.settle()
        try expectNothingBelowTheText(fixture, "before widening")

        fixture.resize(toWidth: 900)
        try await fixture.settle()

        try expectNothingBelowTheText(fixture, "after widening")
    }

    @Test func aFileReadAtItsEndThatGetsShorterLeavesNoSpaceBelowIt() async throws {
        func content(lineCount: Int) -> ProjectFilePreviewContent {
            .text(Self.lines(lineCount).joined(separator: "\n"), isTruncated: false)
        }
        let fixture = try await FilePreviewWindowFixture(content(lineCount: 400))
        defer { fixture.close() }
        fixture.show()
        try await fixture.settle()
        try await fixture.scrollToEnd()

        try await fixture.change(to: content(lineCount: 5))

        let scrollView = try fixture.scrollView()
        #expect(try #require(scrollView.documentView).frame.height == scrollView.contentView.bounds.height)
    }
}
