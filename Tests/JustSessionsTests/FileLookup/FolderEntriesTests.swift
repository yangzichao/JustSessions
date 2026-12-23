import Foundation
import Testing

@testable import JustSessions

struct FolderEntriesTests {
    @Test func listsTheSameFilesAsFileManagerUnderTheSamePaths() throws {
        let folder = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let configuration = folder.appendingPathComponent("dotfiles/claude")
        for path in [
            "one.jsonl", "projects/é 1.jsonl", "projects/deep/er/two.jsonl", "projects/.hidden/three.jsonl", "projects/.four.jsonl",
        ] {
            try writeFile(at: configuration.appendingPathComponent(path))
        }
        let link = folder.appendingPathComponent("claude")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: configuration)
        try FileManager.default.createSymbolicLink(
            at: configuration.appendingPathComponent("projects/link.jsonl"),
            withDestinationURL: configuration.appendingPathComponent("one.jsonl"))
        try FileManager.default.createSymbolicLink(
            at: configuration.appendingPathComponent("projects/loop"), withDestinationURL: configuration)

        for root in [configuration, link.appendingPathComponent("projects"), link, folder.appendingPathComponent("missing")] {
            let files = FolderEntries(of: root)?.regularFilesAtAnyDepth { $0.hasSuffix(".jsonl") } ?? []

            let enumerator = FileManager.default.enumerator(
                at: root, includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles])
            let expected = (enumerator?.compactMap { $0 as? URL } ?? []).filter {
                $0.pathExtension == "jsonl" && $0.isPlainFileNotLinkOrPipe
            }
            #expect(Set(files) == Set(expected))
        }
    }

    private func writeFile(at file: URL) throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("{}".utf8).write(to: file)
    }

    @Test func tellsFoldersFromFiles() throws {
        let folder = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: folder) }
        try writeFile(at: folder.appendingPathComponent("inside/file.txt"))
        try writeFile(at: folder.appendingPathComponent("file.txt"))
        try FileManager.default.createSymbolicLink(
            at: folder.appendingPathComponent("link"), withDestinationURL: folder.appendingPathComponent("inside"))

        let listing = try #require(FolderEntries(of: folder))

        #expect(Set(listing.entries.filter(\.isFolder).map(\.name)) == ["inside"])
        #expect(Set(listing.entries.filter(\.isRegularFile).map(\.name)) == ["file.txt"])
        #expect(Set(listing.entries.map(\.name)) == ["inside", "file.txt", "link"])
    }
}
