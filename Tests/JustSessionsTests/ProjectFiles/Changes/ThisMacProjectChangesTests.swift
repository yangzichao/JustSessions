import Foundation
import Testing

@testable import JustSessions

struct ThisMacProjectChangesTests {
    private let reader = ProjectChangesReader()

    @Test func listsEachChangeSinceTheLastCommit() async throws {
        let repository = try GitRepositoryFixture()
        defer { repository.delete() }
        try repository.write("a\nb\nc\n", to: "keep.txt")
        try repository.write("x\n", to: "old name.txt")
        try repository.write("gone\n", to: "gone.txt")
        try repository.write([0, 1, 2], to: "image.bin")
        try repository.commitAll()
        try repository.write("a\nB\nc\nd\n", to: "keep.txt")
        try repository.git("mv", "old name.txt", "new name.txt")
        try repository.remove("gone.txt")
        try repository.write([3, 4, 5], to: "image.bin")
        try repository.write("one\ntwo\n", to: "sub/new.txt")

        let changes = try await reader.changes(repository.folder.path, .thisMac)

        #expect(changes.repositoryPath == repository.resolvedPath)
        #expect(changes.branch == .named("main"))
        #expect(
            changes.changes == [
                ProjectChange(path: "gone.txt", kind: .deleted, lineCounts: .init(added: 0, removed: 1)),
                ProjectChange(path: "image.bin", kind: .modified, lineCounts: nil),
                ProjectChange(path: "keep.txt", kind: .modified, lineCounts: .init(added: 2, removed: 1)),
                ProjectChange(path: "new name.txt", kind: .renamed(from: "old name.txt"), lineCounts: .init(added: 0, removed: 0)),
                ProjectChange(path: "sub/new.txt", kind: .untracked, lineCounts: nil),
            ])
    }

    @Test func showsEachKindOfFilesDiff() async throws {
        let repository = try GitRepositoryFixture()
        defer { repository.delete() }
        try repository.write("a\nb\n", to: "keep.txt")
        try repository.write("same\n", to: "old.txt")
        try repository.write([0, 1, 2], to: "image.bin")
        try repository.commitAll()
        try repository.write("a\nB\n", to: "keep.txt")
        try repository.git("mv", "old.txt", "renamed.txt")
        try repository.write([3, 4, 5], to: "image.bin")
        try repository.write("fresh\n", to: "new file.txt")
        let changes = try await reader.changes(repository.folder.path, .thisMac)
        func diff(of path: String) async throws -> ProjectFileDiff {
            let change = try #require(changes.changes.first { $0.path == path })
            return try await reader.diff(change, changes.repositoryPath, .thisMac)
        }

        #expect(try await diff(of: "keep.txt").lines == [.hunk("@@ -1,2 +1,2 @@"), .context("a"), .removed("b"), .added("B")])
        #expect(try await diff(of: "new file.txt").lines == [.hunk("@@ -0,0 +1 @@"), .added("fresh")])
        #expect(try await diff(of: "renamed.txt") == .empty)
        #expect(try await diff(of: "image.bin").isBinary)
    }

    @Test func aRepositoryWithoutCommitsComparesWithNothing() async throws {
        let repository = try GitRepositoryFixture()
        defer { repository.delete() }
        try repository.write("staged\n", to: "staged.txt")
        try repository.git("add", "staged.txt")
        try repository.write("loose\n", to: "loose.txt")

        let changes = try await reader.changes(repository.folder.path, .thisMac)

        #expect(changes.branch == .unborn("main"))
        #expect(
            changes.changes == [
                ProjectChange(path: "staged.txt", kind: .added, lineCounts: .init(added: 1, removed: 0)),
                ProjectChange(path: "loose.txt", kind: .untracked, lineCounts: nil),
            ])
        let staged = try #require(changes.changes.first)
        #expect(try await reader.diff(staged, changes.repositoryPath, .thisMac).lines == [.hunk("@@ -0,0 +1 @@"), .added("staged")])
    }

    @Test func aProjectInsideARepositoryShowsTheWholeRepository() async throws {
        let repository = try GitRepositoryFixture()
        defer { repository.delete() }
        try repository.write("x\n", to: "app/main.swift")
        try repository.write("y\n", to: "docs/readme.md")
        try repository.commitAll()
        try repository.write("x2\n", to: "app/main.swift")
        try repository.write("y2\n", to: "docs/readme.md")

        let changes = try await reader.changes(repository.folder.appendingPathComponent("app").path, .thisMac)

        #expect(changes.repositoryPath == repository.resolvedPath)
        #expect(changes.changes.map(\.path) == ["app/main.swift", "docs/readme.md"])
    }

    @Test func aFolderOutsideAnyRepositoryOrMissingSaysSo() async throws {
        let folder = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let missingPath = folder.appendingPathComponent("missing").path

        await #expect(throws: ProjectChangesError.notRepository) {
            try await reader.changes(folder.path, .thisMac)
        }
        await #expect(throws: ProjectChangesError.missingFolder(missingPath)) {
            try await reader.changes(missingPath, .thisMac)
        }
    }

    @Test func noGitOnThePathSaysGitIsMissing() throws {
        let repository = try GitRepositoryFixture()
        defer { repository.delete() }
        let runner = ProjectChangesGitRunner { script, arguments, _ in
            BoundedProcessRunner.result(
                ofExecutable: "/bin/sh", arguments: ["-c", script, "sh"] + arguments, environment: ["PATH": "/bin"], timeout: 30)
        }

        #expect(throws: ProjectChangesError.gitMissing(host: .thisMac)) {
            try runner.output(of: ProjectChangesGitScripts.statusScript, arguments: [repository.folder.path], on: .thisMac)
        }
    }

    /// The command an SSH host runs, quoting and all, run here by `sh` the way `ssh` hands it to the login shell.
    @Test func theCommandForAnSSHHostReadsTheSameChanges() async throws {
        let repository = try GitRepositoryFixture()
        defer { repository.delete() }
        try repository.write("a\n", to: "it's here.txt")
        try repository.commitAll()
        try repository.write("b\n", to: "it's here.txt")
        let remoteRunner = RemoteHostCommandRunner { _, command, timeout in
            BoundedProcessRunner.result(ofExecutable: "/bin/sh", arguments: ["-c", command], timeout: timeout)
        }
        let sshReader = ProjectChangesReader(gitRunner: ProjectChangesGitRunner(remoteRunner: remoteRunner))

        let changes = try await sshReader.changes(repository.folder.path, .ssh("devbox"))
        let change = try #require(changes.changes.first)

        #expect(changes.changes == [ProjectChange(path: "it's here.txt", kind: .modified, lineCounts: .init(added: 1, removed: 1))])
        #expect(
            try await sshReader.diff(change, changes.repositoryPath, .ssh("devbox")).lines == [
                .hunk("@@ -1 +1 @@"), .removed("a"), .added("b"),
            ])
    }
}
