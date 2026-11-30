import Foundation
import Testing

@testable import JustSessions

struct RemoteProjectFolderListingTests {
    private struct ListedName: Hashable {
        let name: String
        let isFolder: Bool
    }

    private func listedNames(_ entries: [ProjectFileEntry]) -> Set<ListedName> {
        Set(entries.map { ListedName(name: $0.name, isFolder: $0.isFolder) })
    }

    @Test func theScriptListsHiddenEntriesNamesWithSpacesAndLinksToFoldersAsFolders() throws {
        let project = try ProjectFilesFixture()
        defer { project.remove() }
        try project.write("KEY=1", to: ".env")
        try project.write("hi", to: "a b.txt")
        try project.makeFolder("src")
        try project.makeFolder("real-docs")
        try project.link("docs", to: "real-docs")
        try project.link("broken", to: "nowhere")

        let entries = try RemoteProjectFolderListing.children(
            of: project.path, on: "devbox", runner: ProjectFilesFixture.localShellRunner)

        #expect(
            listedNames(entries) == [
                ListedName(name: ".env", isFolder: false), ListedName(name: "a b.txt", isFolder: false),
                ListedName(name: "src", isFolder: true), ListedName(name: "real-docs", isFolder: true),
                ListedName(name: "docs", isFolder: true), ListedName(name: "broken", isFolder: false),
            ])
        #expect(entries.first { $0.name == "a b.txt" }?.path == project.path + "/a b.txt")
    }

    @Test func anEmptyFolderListsNothing() throws {
        let project = try ProjectFilesFixture()
        defer { project.remove() }

        let entries = try RemoteProjectFolderListing.children(
            of: project.path, on: "devbox", runner: ProjectFilesFixture.localShellRunner)

        #expect(entries.isEmpty)
    }

    @Test func aMissingFolderIsReportedAsMissing() throws {
        let project = try ProjectFilesFixture()
        defer { project.remove() }
        let missingPath = project.path + "/gone"

        #expect(throws: ProjectFolderListingError.missingFolder(missingPath)) {
            try RemoteProjectFolderListing.children(of: missingPath, on: "devbox", runner: ProjectFilesFixture.localShellRunner)
        }
    }

    @Test func linesAShellProfilePrintsBeforeTheMarkerAreIgnored() {
        let output = "Welcome to devbox\nd/not-a-folder\n\(RemoteProjectFolderListing.outputStartMarker)\nd/src\nf/a.txt\n"

        let entries = RemoteProjectFolderListing.entries(inOutput: output, folderPath: "/home/me/api")

        #expect(
            entries == [
                ProjectFileEntry(name: "src", path: "/home/me/api/src", isFolder: true),
                ProjectFileEntry(name: "a.txt", path: "/home/me/api/a.txt", isFolder: false),
            ])
    }

    @Test func connectionAndTimeoutFailuresSayWhatHappened() {
        let recorder = RemoteCommandRecorder()

        #expect(throws: ProjectFolderListingError.couldNotConnect(host: "devbox")) {
            try RemoteProjectFolderListing.children(
                of: "/srv", on: "devbox",
                runner: recorder.runner(answering: (RemoteHostCommandRunner.connectionFailureExitStatus, "ssh: no route")))
        }
        #expect(throws: ProjectFolderListingError.didNotFinish(host: "devbox")) {
            try RemoteProjectFolderListing.children(of: "/srv", on: "devbox", runner: recorder.runner(answering: nil))
        }
        #expect(throws: ProjectFolderListingError.failed(host: "devbox", output: "sh: not found")) {
            try RemoteProjectFolderListing.children(of: "/srv", on: "devbox", runner: recorder.runner(answering: (0, "sh: not found")))
        }
        #expect(recorder.commands.map(\.host) == ["devbox", "devbox", "devbox"])
    }
}
