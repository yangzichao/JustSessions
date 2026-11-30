import Foundation
import Testing

@testable import JustSessions

@MainActor
struct FolderChangeWatcherTests {
    private final class ReportedFolders {
        var paths: Set<String> = []
    }

    @Test func anEventPathLosesItsFinalSlashAndThePrivatePrefixTheWatchedPathLacks() {
        #expect(FolderChangeWatcher.folderPath(ofEventPath: "/Users/me/api/src/", watchedRootPath: "/Users/me/api") == "/Users/me/api/src")
        #expect(FolderChangeWatcher.folderPath(ofEventPath: "/private/var/folders/x/", watchedRootPath: "/var/folders") == "/var/folders/x")
        #expect(
            FolderChangeWatcher.folderPath(ofEventPath: "/private/var/folders/x/", watchedRootPath: "/private/var/folders")
                == "/private/var/folders/x")
        #expect(FolderChangeWatcher.folderPath(ofEventPath: "/", watchedRootPath: "/") == "/")
    }

    @Test(
        .enabled(
            if: ProcessInfo.processInfo.environment["JUSTSESSIONS_LIVE_FSEVENTS"] == "1",
            "Waits for fseventsd, which a busy Mac can hold back for over a minute; set JUSTSESSIONS_LIVE_FSEVENTS=1"))
    func aFileWrittenInASubfolderReportsThatSubfolder() async throws {
        let project = try ProjectFilesFixture()
        defer { project.remove() }
        try project.makeFolder("src")
        let reportedFolders = ReportedFolders()
        let watcher = try #require(FolderChangeWatcher(watching: project.path) { reportedFolders.paths.formUnion($0.folderPaths) })
        defer { watcher.stop() }

        try project.write("print(1)", to: "src/main.swift")

        let sourceFolder = project.path + "/src"
        try await ProjectFilesWaiting.until { reportedFolders.paths.contains(sourceFolder) }
        #expect(reportedFolders.paths.contains(sourceFolder))
    }
}
