import AppKit
import Testing

@testable import JustSessions

@MainActor
struct MarkdownNearbyBlocksTests {
    private static func markdown(sectionCount: Int) -> ProjectFilePreviewContent {
        let text = (0..<sectionCount).map { section in
            """
            ## Section \(section)

            The panel sits below the tab bar, which runs above the terminal and the panel, and always leaves room for the button. A drag is measured in window coordinates, so the panes **never** shake.

            - Folders come first, then files, each in Finder's order.
            - A folder is listed each time it is expanded.

            ```swift
            let width = min(max(proposedWidth.rounded(), minimumWidth), maximumWidth)
            let height = width * 2
            ```

            | Name | What it holds |
            | --- | --- |
            | `first` | A cell with enough words in it that it wraps onto a second and a third row in a narrow column |

            """
        }.joined(separator: "\n")
        return .markdown(PreparedTranscriptMarkdown(text: text), source: text, isTruncated: false)
    }

    private func textTops(_ fixture: FilePreviewWindowFixture) throws -> [String: CGFloat] {
        let clipView = try fixture.scrollView().contentView
        var tops: [String: CGFloat] = [:]
        for textView in try fixture.textViews() where !textView.string.isEmpty {
            tops[textView.string] = textView.convert(textView.bounds, to: clipView).minY - clipView.bounds.minY
        }
        return tops
    }

    private func widestParagraphInSight(_ fixture: FilePreviewWindowFixture) throws -> CGFloat {
        let clipView = try fixture.scrollView().contentView
        let paragraphs = try fixture.textViews().filter {
            $0.string.hasPrefix("The panel sits") && $0.convert($0.bounds, to: clipView).intersects(clipView.bounds)
        }
        return try #require(paragraphs.map(\.frame.width).max())
    }

    private func sectionsInSight(_ fixture: FilePreviewWindowFixture) throws -> [String] {
        let viewportHeight = try fixture.scrollView().contentView.bounds.height
        return try textTops(fixture).filter { $0.key.hasPrefix("Section ") && (0..<viewportHeight - 20).contains($0.value) }
            .sorted { $0.value < $1.value }.map(\.key)
    }

    @Test func aLongFileShowsItsTopAtOnceAndBuildsOnlyWhatIsNear() async throws {
        let fixture = try await FilePreviewWindowFixture(Self.markdown(sectionCount: 200))
        defer { fixture.close() }

        fixture.show()
        #expect(try sectionsInSight(fixture).first == "Section 0")
        try await fixture.settle()

        #expect(try textTops(fixture).keys.filter { $0.hasPrefix("Section ") }.count < 20)
    }

    @Test func jumpingAnywhereShowsTheTextThereAndScrollingUpMovesItByAsMuch() async throws {
        let fixture = try await FilePreviewWindowFixture(Self.markdown(sectionCount: 200))
        defer { fixture.close() }
        fixture.show()
        try await fixture.settle()

        try fixture.scroll(toY: 30_000)
        try await fixture.settle()
        #expect(try !sectionsInSight(fixture).isEmpty)

        for _ in 0..<12 {
            let section = try #require(try sectionsInSight(fixture).first)
            let topBefore = try #require(try textTops(fixture)[section])
            let clipView = try fixture.scrollView().contentView
            try fixture.scroll(toY: clipView.bounds.minY - 500)
            try await fixture.settle()
            let topAfter = try #require(try textTops(fixture)[section])
            #expect(abs(topAfter - topBefore - 500) <= 1)
            #expect(try !sectionsInSight(fixture).isEmpty)
        }
    }

    @Test func theEndOfTheFileCanBeReached() async throws {
        let fixture = try await FilePreviewWindowFixture(Self.markdown(sectionCount: 100))
        defer { fixture.close() }
        fixture.show()
        try await fixture.settle()

        try await fixture.scrollToEnd()

        #expect(try sectionsInSight(fixture).last == "Section 99")
    }

    @Test func selectingAllCopiesTheWholeFileAlthoughOnlyNearbyBlocksAreBuilt() async throws {
        let fixture = try await FilePreviewWindowFixture(Self.markdown(sectionCount: 200))
        defer { fixture.close() }
        fixture.show()
        try await fixture.settle()
        let textView = try #require(try fixture.textViews().first as? TranscriptTextView)
        let coordinator = try #require(textView.selectionCoordinator)

        textView.selectAll(nil)

        let copied = try #require(coordinator.copiedText())
        #expect(copied.hasPrefix("Section 0\n\nThe panel sits"))
        #expect((0..<200).allSatisfy { copied.contains("Section \($0)\n") })
        #expect(copied.contains("• Folders come first, then files, each in Finder's order.\n• A folder is listed"))
        #expect(copied.hasSuffix("first\tA cell with enough words in it that it wraps onto a second and a third row in a narrow column"))

        try await fixture.scrollToEnd()
        #expect(coordinator.copiedText() == copied)
        let lastHeading = try #require(try fixture.textViews().first { $0.string == "Section 199" })
        #expect(lastHeading.selectedRange() == NSRange(location: 0, length: 11))
    }

    @Test func returningShowsTheSamePlaceFromTheFirstLayoutOn() async throws {
        let fixture = try await FilePreviewWindowFixture(Self.markdown(sectionCount: 200))
        defer { fixture.close() }
        fixture.show()
        try await fixture.settle()
        try fixture.scroll(toY: 24_000)
        try await fixture.settle()
        let section = try #require(try sectionsInSight(fixture).first)
        let top = try #require(try textTops(fixture)[section])

        fixture.show()
        let topAtFirst = try #require(try textTops(fixture)[section])
        try await fixture.settle()
        let topOnceSettled = try #require(try textTops(fixture)[section])

        #expect(abs(topAtFirst - top) <= 40)
        #expect(abs(topOnceSettled - top) <= 1)
    }

    @Test func aNewWidthWrapsTheTextInSightAgainAndKeepsItsPlace() async throws {
        let fixture = try await FilePreviewWindowFixture(Self.markdown(sectionCount: 200))
        defer { fixture.close() }
        fixture.show()
        try await fixture.settle()
        try fixture.scroll(toY: 24_000)
        try await fixture.settle()
        let sections = try sectionsInSight(fixture)

        for width in stride(from: CGFloat(470), through: 360, by: -10) { fixture.resize(toWidth: width) }
        try await fixture.settle()
        try await Task.sleep(for: .milliseconds(200))
        try await fixture.settle()

        let sectionsNow = try sectionsInSight(fixture)
        #expect(sectionsNow.contains { sections.contains($0) })
        #expect(try widestParagraphInSight(fixture) <= 360 - 2 * TranscriptColumnLayout.gutterWidth + 1)
    }

    @Test func draggingTheEdgeOutAndBackReturnsToTheRowBeingRead() async throws {
        let fixture = try await FilePreviewWindowFixture(Self.markdown(sectionCount: 200), size: CGSize(width: 320, height: 700))
        defer { fixture.close() }
        fixture.show()
        try await fixture.settle()
        try fixture.scroll(toY: 24_000)
        try await fixture.settle()
        let paragraphTop = try #require(try topOfNextParagraph(fixture))
        try fixture.scroll(toY: try fixture.scrollView().contentView.bounds.minY + paragraphTop + 100)
        try await fixture.settle()
        let section = try #require(try sectionsInSight(fixture).first)
        let top = try #require(try textTops(fixture)[section])

        for _ in 0..<2 {
            for width in stride(from: CGFloat(340), through: 900, by: 40) { fixture.resize(toWidth: width) }
            try await fixture.settle()
            try await Task.sleep(for: .milliseconds(200))
            for width in stride(from: CGFloat(860), through: 320, by: -20) { fixture.resize(toWidth: width) }
            try await fixture.settle()
            try await Task.sleep(for: .milliseconds(200))
            try await fixture.settle()
        }

        let topAfterwards = try #require(try textTops(fixture)[section])
        #expect(abs(topAfterwards - top) <= 1)
    }

    private func topOfNextParagraph(_ fixture: FilePreviewWindowFixture) throws -> CGFloat? {
        let clipView = try fixture.scrollView().contentView
        return try fixture.textViews().filter { $0.string.hasPrefix("The panel sits") }
            .map { $0.convert($0.bounds, to: clipView).minY - clipView.bounds.minY }.filter { $0 > 0 }.min()
    }

    @Test func aFileThatGrowsOrShrinksOnDiskShowsItsNewText() async throws {
        let fixture = try await FilePreviewWindowFixture(Self.markdown(sectionCount: 3))
        defer { fixture.close() }
        fixture.show()
        try await fixture.settle()

        try await fixture.change(to: Self.markdown(sectionCount: 150))
        try await fixture.scrollToEnd()
        #expect(try sectionsInSight(fixture).last == "Section 149")

        try await fixture.change(to: Self.markdown(sectionCount: 2))
        #expect(try sectionsInSight(fixture).last == "Section 1")
        #expect(try textTops(fixture)["Section 2"] == nil)
    }
}
