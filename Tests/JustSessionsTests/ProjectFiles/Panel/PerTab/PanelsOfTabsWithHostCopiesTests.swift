import Foundation
import Testing

@testable import JustSessions

@MainActor
struct PanelsOfTabsWithHostCopiesTests {
    private let project = ProjectLocation(host: .ssh("devbox"), path: "/srv/api")
    private let firstTab = UUID()
    private let secondTab = UUID()

    private func makePanels() -> ProjectFilesPanels {
        let pngBytes = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 0x0D])
        let loader = ProjectFilePreviewLoader { file in
            try ProjectFilePreviewLoader.content(of: file, copiesFolder: ProjectFilePreviewLoader.remoteCopiesFolder) { _, _ in
                ProjectFileBytes(data: pngBytes, byteCount: Int64(pngBytes.count))
            }
        }
        return ProjectFilesPanels(
            firstPanel: ProjectFilesPanelModel(
                browser: ProjectFileBrowser(lister: FakeProjectFolders([:]).lister, folderWatching: .off),
                makePreview: { ProjectFilePreviewModel(loader: loader, folderWatching: .off) },
                changes: ProjectChangesModel(reader: FakeProjectChangesReader().reader, folderWatching: .off)))
    }

    private func shownCopy(in panels: ProjectFilesPanels) async throws -> URL {
        try await ProjectFilesWaiting.until { panels.shown.fileGroupPreview.content != nil }
        return try #require(panels.shown.fileGroupPreview.content?.wholeFileURL)
    }

    private func exists(_ url: URL) -> Bool { FileManager.default.fileExists(atPath: url.path) }

    @Test func eachTabHasItsOwnCopyOfAHostsImageAndClosingTheTabRemovesIt() async throws {
        let panels = makePanels()
        let image = ProjectFileReference(host: project.host, path: "/srv/api/logo.png", projectPath: project.path)
        panels.follow(project, for: .tab(firstTab), hostIsDisconnected: false)
        panels.shown.openFile(image, keepsOpen: true)
        let sharedCopy = try await shownCopy(in: panels)

        panels.follow(project, for: .tab(secondTab), hostIsDisconnected: false)
        #expect(panels.shown.fileGroupPreview.content == .image(sharedCopy))
        panels.shown.selectTab(.files)
        panels.follow(project, for: .tab(firstTab), hostIsDisconnected: false)
        let firstTabsCopy = try await shownCopy(in: panels)
        #expect(firstTabsCopy != sharedCopy)
        #expect(exists(sharedCopy))

        panels.closePanels(ofTabsOtherThan: [firstTab])
        #expect(!exists(sharedCopy))
        #expect(exists(firstTabsCopy))

        panels.shown.closeFile(image)
        #expect(!exists(firstTabsCopy))
    }
}
