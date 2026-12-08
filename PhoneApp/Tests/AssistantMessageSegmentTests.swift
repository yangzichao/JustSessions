import Testing

@testable import JustSessions

struct AssistantMessageSegmentTests {
    @Test func splitsParagraphsHeadingsAndCodeBlocks() {
        let text = """
            ## Plan
            First **step**.
            Second line.

            ```swift
            let value = 1
            ```
            Done.
            """
        #expect(
            AssistantMessageSegment.parse(text) == [
                .heading("Plan"), .paragraph("First **step**.\nSecond line."), .codeBlock("let value = 1"), .paragraph("Done."),
            ])
    }

    @Test func bulletsBecomeDots() {
        #expect(AssistantMessageSegment.parse("- one\n  * two") == [.paragraph("• one\n  • two")])
    }

    @Test func unterminatedCodeBlockKeepsItsLines() {
        #expect(AssistantMessageSegment.parse("```\nline one\nline two") == [.codeBlock("line one\nline two")])
    }

    @Test func hashWithoutSpaceIsNotAHeading() {
        #expect(AssistantMessageSegment.parse("#123 is the issue") == [.paragraph("#123 is the issue")])
    }
}
