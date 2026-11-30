import Foundation
import Testing

@testable import JustSessions

struct ProjectFilePreviewLoaderTests {
    private final class ReadLimits: @unchecked Sendable {
        private let lock = NSLock()
        private var recordedLimits: [Int] = []

        var limits: [Int] { lock.withLock { recordedLimits } }

        func note(_ limit: Int) { lock.withLock { recordedLimits.append(limit) } }
    }

    private let pngHeader = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 0x0D])

    private func remoteFile(_ name: String) -> ProjectFileReference {
        ProjectFileReference(host: .ssh("devbox"), path: "/home/me/api/\(name)", projectPath: "/home/me/api")
    }

    @Test func markdownIsPreparedAsTheReaderRendersIt() throws {
        let copies = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: copies) }
        let markdown = "# Plan\n\n- one\n"

        let content = try ProjectFilePreviewLoader.content(of: remoteFile("PLAN.md"), copiesFolder: copies) { _, _ in
            ProjectFileBytes(data: Data(markdown.utf8), byteCount: Int64(markdown.utf8.count))
        }

        #expect(content == .markdown(PreparedTranscriptMarkdown(text: markdown), isTruncated: false))
    }

    @Test func textPastTheLimitShowsItsBeginningAndSaysSo() throws {
        let copies = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: copies) }

        let content = try ProjectFilePreviewLoader.content(of: remoteFile("server.log"), copiesFolder: copies) { _, limit in
            ProjectFileBytes(data: Data(repeating: UInt8(ascii: "a"), count: limit), byteCount: 5_000_000)
        }

        guard case .text(let text, let isTruncated) = content else {
            Issue.record("Expected text, got \(content)")
            return
        }
        #expect(text.utf8.count == ProjectFilePreviewContent.textByteLimit)
        #expect(isTruncated)
    }

    @Test func anImageOnThisMacPreviewsInPlace() throws {
        let project = try ProjectFilesFixture()
        defer { project.remove() }
        let copies = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: copies) }
        let imageURL = try project.write(pngHeader, to: "logo.png")
        let file = ProjectFileReference(host: .thisMac, path: imageURL.path, projectPath: project.path)

        let content = try ProjectFilePreviewLoader.content(of: file, copiesFolder: copies) { path, limit in
            try ThisMacProjectFileReading.bytes(of: path, upTo: limit)
        }
        ProjectFilePreviewLoader.removeCopy(content, copiesFolder: copies)

        #expect(content == .quickLook(imageURL))
        #expect(FileManager.default.fileExists(atPath: imageURL.path))
        #expect(try FileManager.default.contentsOfDirectory(atPath: copies.path).isEmpty)
    }

    @Test func anImageOnAnSSHHostIsCopiedWholeUnderItsNameAndRemovedAfter() throws {
        let copies = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: copies) }
        let wholeImage = pngHeader + Data(repeating: 1, count: ProjectFilePreviewContent.textByteLimit)
        let readLimits = ReadLimits()

        let content = try ProjectFilePreviewLoader.content(of: remoteFile("logo.png"), copiesFolder: copies) { _, limit in
            readLimits.note(limit)
            return ProjectFileBytes(data: wholeImage.prefix(limit), byteCount: Int64(wholeImage.count))
        }

        guard case .quickLook(let copyURL) = content else {
            Issue.record("Expected a Quick Look copy, got \(content)")
            return
        }
        #expect(readLimits.limits == [ProjectFilePreviewContent.textByteLimit, ProjectFilePreviewContent.remoteQuickLookByteLimit])
        #expect(copyURL.lastPathComponent == "logo.png")
        #expect(copyURL.deletingLastPathComponent().deletingLastPathComponent().standardizedFileURL == copies.standardizedFileURL)
        #expect(try Data(contentsOf: copyURL) == wholeImage)

        ProjectFilePreviewLoader.removeCopy(content, copiesFolder: copies)

        #expect(try FileManager.default.contentsOfDirectory(atPath: copies.path).isEmpty)
    }

    @Test func aFileOnAnSSHHostTooLargeToCopyIsNotRead() throws {
        let copies = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: copies) }
        let readLimits = ReadLimits()
        let byteCount = Int64(ProjectFilePreviewContent.remoteQuickLookByteLimit) + 1

        let content = try ProjectFilePreviewLoader.content(of: remoteFile("movie.mov"), copiesFolder: copies) { _, limit in
            readLimits.note(limit)
            return ProjectFileBytes(data: Data([0, 0, 0, 0x18]), byteCount: byteCount)
        }

        #expect(content == .tooLargeToCopy(byteCount: byteCount))
        #expect(readLimits.limits == [ProjectFilePreviewContent.textByteLimit])
        #expect(try FileManager.default.contentsOfDirectory(atPath: copies.path).isEmpty)
    }
}
