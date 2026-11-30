import Foundation
import Testing

@testable import JustSessions

struct ProjectFilePreviewKindTests {
    private let someText = Data("# Title\n".utf8)

    @Test(arguments: ["README.md", "NOTES.MD", "guide.markdown", "a.mdown", "b.mkd", "c.mkdn"])
    func markdownFilesRenderAsMarkdown(name: String) {
        #expect(ProjectFilePreviewKind.kind(ofFileNamed: name, leadingBytes: someText) == .markdown)
    }

    @Test(arguments: ["main.swift", "Makefile", "data.json", ".env", "page.html", "notes.txt", "empty"])
    func otherTextFilesShowAsText(name: String) {
        #expect(ProjectFilePreviewKind.kind(ofFileNamed: name, leadingBytes: someText) == .text)
    }

    @Test(arguments: ["logo.png", "photo.JPG", "icon.svg", "scan.tiff", "anim.gif"])
    func imagesShowAsImagesWhateverTheirBytes(name: String) {
        #expect(ProjectFilePreviewKind.kind(ofFileNamed: name, leadingBytes: someText) == .image)
        #expect(ProjectFilePreviewKind.kind(ofFileNamed: name, leadingBytes: Data([0x89, 0x50, 0, 0])) == .image)
    }

    @Test(arguments: ["paper.pdf", "letter.rtf"])
    func documentsAndRichTextGoToQuickLook(name: String) {
        #expect(ProjectFilePreviewKind.kind(ofFileNamed: name, leadingBytes: someText) == .quickLook)
    }

    @Test func aZeroByteNearTheStartMakesAnyFileBinary() {
        var bytes = Data(repeating: UInt8(ascii: "a"), count: ProjectFilePreviewKind.binarySniffByteCount - 1)
        bytes.append(0)

        #expect(ProjectFilePreviewKind.kind(ofFileNamed: "notes.md", leadingBytes: bytes) == .quickLook)
    }

    @Test func aZeroBytePastTheSniffedStartLeavesTextAsText() {
        var bytes = Data(repeating: UInt8(ascii: "a"), count: ProjectFilePreviewKind.binarySniffByteCount)
        bytes.append(0)

        #expect(ProjectFilePreviewKind.kind(ofFileNamed: "server.log", leadingBytes: bytes) == .text)
    }
}
