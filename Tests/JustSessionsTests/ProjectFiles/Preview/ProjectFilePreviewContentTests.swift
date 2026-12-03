import Foundation
import Testing

@testable import JustSessions

struct ProjectFilePreviewContentTests {
    @Test func markdownTextAndCodeAreTextAndCopiedFilesAreNot() {
        let fileURL = URL(fileURLWithPath: "/tmp/file")
        let shownContent: [(ProjectFilePreviewContent, Bool)] = [
            (.markdown(PreparedTranscriptMarkdown(text: "# Plan"), source: "# Plan", isTruncated: false), true),
            (.text("notes", isTruncated: true), true),
            (.code(ProjectFileCode(text: "let a = 1", tokens: []), isTruncated: false), true),
            (.image(fileURL), false),
            (.media(ProjectFileMedia(fileURL: fileURL, isAudioOnly: true, modificationDate: nil)), false),
            (.quickLook(fileURL), false),
            (.tooLargeToCopy(byteCount: 30_000_000), false),
        ]

        for (content, isText) in shownContent {
            #expect(content.isText == isText, "\(content)")
        }
    }
}
