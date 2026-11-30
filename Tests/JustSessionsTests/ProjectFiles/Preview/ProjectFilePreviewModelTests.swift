import Foundation
import Testing

@testable import JustSessions

@MainActor
struct ProjectFilePreviewModelTests {
    private func waitForRead(_ preview: ProjectFilePreviewModel) async throws {
        try await ProjectFilesWaiting.until { !preview.isLoading }
        #expect(!preview.isLoading)
    }

    @Test func aFileThatCannotBeReadSaysWhyAndShowsNothing() async throws {
        let loader = ProjectFilePreviewLoader { file in
            if file.name == "gone.md" { throw ProjectFileReadingError.missingFile(file.path) }
            return .text("hi", isTruncated: false)
        }
        let preview = ProjectFilePreviewModel(loader: loader, folderWatching: .off)
        let readableFile = ProjectFileReference(host: .ssh("devbox"), path: "/srv/a.txt", projectPath: "/srv")
        let missingFile = ProjectFileReference(host: .ssh("devbox"), path: "/srv/gone.md", projectPath: "/srv")

        preview.show(readableFile)
        try await waitForRead(preview)

        #expect(preview.content == .text("hi", isTruncated: false))
        #expect(preview.failure == nil)

        preview.show(missingFile)
        try await waitForRead(preview)

        #expect(preview.content == nil)
        #expect(preview.failure == ProjectFileReadingError.missingFile("/srv/gone.md").localizedDescription)
    }

    @Test func aCopyOfAnSSHHostsFileIsRemovedWhenThePreviewCloses() async throws {
        let pngBytes = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 0x0D])
        let loader = ProjectFilePreviewLoader { file in
            try ProjectFilePreviewLoader.content(of: file, copiesFolder: ProjectFilePreviewLoader.remoteCopiesFolder) { _, _ in
                ProjectFileBytes(data: pngBytes, byteCount: Int64(pngBytes.count))
            }
        }
        let preview = ProjectFilePreviewModel(loader: loader, folderWatching: .off)
        preview.show(ProjectFileReference(host: .ssh("devbox"), path: "/srv/logo.png", projectPath: "/srv"))
        try await waitForRead(preview)
        guard case .quickLook(let copyURL) = preview.content else {
            Issue.record("Expected a Quick Look copy, got \(String(describing: preview.content))")
            return
        }
        #expect(FileManager.default.fileExists(atPath: copyURL.path))

        preview.clear()

        #expect(!FileManager.default.fileExists(atPath: copyURL.deletingLastPathComponent().path))
        #expect(preview.file == nil)
    }

    @Test func aFileOnThisMacReadsAgainWhenItsFolderChanges() async throws {
        let project = try ProjectFilesFixture()
        defer { project.remove() }
        let fileURL = try project.write("first", to: "notes.txt")
        let folderWatching = FakeFolderWatching()
        let preview = ProjectFilePreviewModel(folderWatching: folderWatching.folderWatching)

        preview.show(ProjectFileReference(host: .thisMac, path: fileURL.path, projectPath: project.path))
        try await ProjectFilesWaiting.until { preview.content == .text("first", isTruncated: false) }
        #expect(folderWatching.watchedRootPaths == [project.path])
        try project.write("second", to: "notes.txt")
        folderWatching.reportChange(in: project.path)
        try await ProjectFilesWaiting.until { preview.content == .text("second", isTruncated: false) }

        #expect(preview.content == .text("second", isTruncated: false))
        preview.clear()
        #expect(folderWatching.watchedRootPaths.isEmpty)
    }
}
