import Foundation
import Testing

@testable import JustSessions

struct ThisMacProjectFilesTests {
    @Test func aLinkToAFolderListsAsAFolderAndABrokenLinkAsAFile() throws {
        let project = try ProjectFilesFixture()
        defer { project.remove() }
        try project.makeFolder("real-docs")
        try project.link("docs", to: "real-docs")
        try project.link("broken", to: "nowhere")
        try project.write("", to: ".env")

        let entries = try ThisMacProjectFolderListing.children(of: project.path)

        #expect(
            ProjectFileListingRules.listed(entries) == [
                ProjectFileEntry(name: "docs", path: project.path + "/docs", isFolder: true),
                ProjectFileEntry(name: "real-docs", path: project.path + "/real-docs", isFolder: true),
                ProjectFileEntry(name: ".env", path: project.path + "/.env", isFolder: false),
                ProjectFileEntry(name: "broken", path: project.path + "/broken", isFolder: false),
            ])
    }

    @Test func aMissingFolderIsReportedAsMissing() throws {
        let project = try ProjectFilesFixture()
        defer { project.remove() }
        let missingPath = project.path + "/gone"

        #expect(throws: ProjectFolderListingError.missingFolder(missingPath)) {
            try ThisMacProjectFolderListing.children(of: missingPath)
        }
    }

    @Test func aFileIsReadUpToTheLimitWithItsWholeSize() throws {
        let project = try ProjectFilesFixture()
        defer { project.remove() }
        let fileURL = try project.write("0123456789", to: "digits.txt")

        #expect(try ThisMacProjectFileReading.bytes(of: fileURL.path, upTo: 4) == ProjectFileBytes(data: Data("0123".utf8), byteCount: 10))
        #expect(try ThisMacProjectFileReading.bytes(of: fileURL.path, upTo: 100).isWhole)
    }

    @Test func aMissingFileIsReportedAsMissing() throws {
        let project = try ProjectFilesFixture()
        defer { project.remove() }
        let missingPath = project.path + "/gone.md"

        #expect(throws: ProjectFileReadingError.missingFile(missingPath)) {
            try ThisMacProjectFileReading.bytes(of: missingPath, upTo: 10)
        }
    }
}
