import Foundation
import Testing

@testable import JustSessions

struct ProjectFilePathTests {
    @Test func aChildPathJoinsWithOneSlash() {
        #expect(ProjectFilePath.child(named: "a.md", in: "/p") == "/p/a.md")
        #expect(ProjectFilePath.child(named: "etc", in: "/") == "/etc")
    }

    @Test func theParentOfATopLevelPathIsTheRoot() {
        #expect(ProjectFilePath.parent(of: "/p/docs/a.md") == "/p/docs")
        #expect(ProjectFilePath.parent(of: "/etc") == "/")
    }

    @Test func aRelativePathIsBelowTheProjectOrTheWholePath() {
        #expect(ProjectFilePath.relative("/p/docs/a.md", toProject: "/p") == "docs/a.md")
        #expect(ProjectFilePath.relative("/p/docs/a.md", toProject: "/p/") == "docs/a.md")
        #expect(ProjectFilePath.relative("/project/a.md", toProject: "/p") == "/project/a.md")
    }

    @Test func aFileNamesItsFolderInTheProjectButNotTheProjectsTop() {
        let nestedFile = ProjectFileReference(host: .thisMac, path: "/p/Sources/App/main.swift", projectPath: "/p")
        let topFile = ProjectFileReference(host: .thisMac, path: "/p/AGENTS.md", projectPath: "/p")

        #expect(nestedFile.relativeFolder == "Sources/App")
        #expect(topFile.relativeFolder == nil)
    }

    @Test func aFileOnAnSSHHostIsCopiedAsHostColonPath() {
        let remoteFile = ProjectFileReference(host: .ssh("devbox"), path: "/home/me/api/README.md", projectPath: "/home/me/api")
        let localFile = ProjectFileReference(host: .thisMac, path: "/Users/me/api/README.md", projectPath: "/Users/me/api")

        #expect(remoteFile.copyablePath == "devbox:/home/me/api/README.md")
        #expect(remoteFile.fileURLOnThisMac == nil)
        #expect(remoteFile.relativePath == "README.md")
        #expect(localFile.copyablePath == "/Users/me/api/README.md")
        #expect(localFile.fileURLOnThisMac?.path == "/Users/me/api/README.md")
    }
}
