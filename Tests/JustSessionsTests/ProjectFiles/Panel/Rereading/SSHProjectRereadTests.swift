import Foundation
import Testing

@testable import JustSessions

@MainActor
struct SSHProjectRereadTests {
    @Test func aCLIStoppingReadsTheShownFoldersTheChangesAndTheOpenFileAgain() async throws {
        let setup = SSHProjectPanelSetup()
        try await setup.showProjectWithItsSourceFolderAndNotesOpen()
        let foldersRead = setup.folders.requests.sorted()
        #expect(foldersRead == [SSHProjectPanelSetup.projectPath, SSHProjectPanelSetup.sourceFolderPath])
        #expect(setup.changesReader.changesReads.count == 1)
        #expect(setup.previewReads.value == [SSHProjectPanelSetup.notesPath])

        setup.previewContent.update { $0 = .text("notes, edited", isTruncated: false) }
        setup.panel.rereadSSHProject(after: .cliStopped)
        try await setup.waitUntilRead()

        #expect(setup.folders.requests.sorted() == (foldersRead + foldersRead).sorted())
        #expect(setup.changesReader.changesReads.count == 2)
        #expect(setup.previewReads.value == [SSHProjectPanelSetup.notesPath, SSHProjectPanelSetup.notesPath])
        #expect(setup.preview.content == .text("notes, edited", isTruncated: false))
    }

    @Test func theWindowComingForwardRereadsAtMostOnceInFiveSecondsAndACLIStoppingAlways() async throws {
        let setup = SSHProjectPanelSetup()
        try await setup.showProjectWithItsSourceFolderAndNotesOpen()
        let start = ContinuousClock.now

        setup.panel.rereadSSHProject(after: .windowCameForward, at: start)
        #expect(setup.isReading)
        try await setup.waitUntilRead()

        setup.panel.rereadSSHProject(after: .windowCameForward, at: start + .seconds(4))
        #expect(!setup.isReading)

        setup.panel.rereadSSHProject(after: .cliStopped, at: start + .seconds(4.5))
        #expect(setup.isReading)
        try await setup.waitUntilRead()

        setup.panel.rereadSSHProject(after: .windowCameForward, at: start + .seconds(9))
        #expect(!setup.isReading)

        setup.panel.rereadSSHProject(after: .windowCameForward, at: start + .seconds(9.5))
        #expect(setup.isReading)
        try await setup.waitUntilRead()
        #expect(setup.changesReader.changesReads.count == 4)
    }

    @Test func aProjectOnThisMacIsLeftToItsFolderWatching() async throws {
        let setup = SSHProjectPanelSetup(host: .thisMac)
        try await setup.showProjectWithItsSourceFolderAndNotesOpen()

        setup.panel.rereadSSHProject(after: .cliStopped)

        #expect(!setup.isReading)
    }

    @Test func aHiddenPanelOrADisconnectedHostIsNotRead() async throws {
        let setup = SSHProjectPanelSetup()
        try await setup.showProjectWithItsSourceFolderAndNotesOpen()

        setup.panel.setShown(false)
        setup.panel.rereadSSHProject(after: .cliStopped)
        #expect(!setup.isReading)

        setup.panel.setShown(true)
        try await setup.waitUntilRead()
        setup.panel.setHostDisconnected(true)
        setup.panel.rereadSSHProject(after: .cliStopped)
        #expect(!setup.isReading)
    }

    @Test func aFileCopiedOverIsNotCopiedAgainButAFileThatFailedIsReadAgain() async throws {
        let media = ProjectFileMedia(fileURL: URL(fileURLWithPath: "/tmp/clip.mp4"), isAudioOnly: false, modificationDate: nil)
        let copied = SSHProjectPanelSetup(previewContent: .media(media))
        try await copied.showProjectWithItsSourceFolderAndNotesOpen()
        copied.panel.rereadSSHProject(after: .cliStopped)
        #expect(copied.panel.changes.isLoading)
        #expect(!copied.preview.isLoading)

        let failed = SSHProjectPanelSetup(previewContent: nil)
        try await failed.showProjectWithItsSourceFolderAndNotesOpen()
        #expect(failed.preview.failure != nil)
        failed.previewContent.update { $0 = .text("notes", isTruncated: false) }
        failed.panel.rereadSSHProject(after: .cliStopped)
        #expect(failed.preview.isLoading)
        try await failed.waitUntilRead()
        #expect(failed.preview.content == .text("notes", isTruncated: false))
    }
}
