import Testing

@testable import JustSessions

@MainActor
struct ProjectChangesModelTests {
    private let project = ProjectLocation(host: .thisMac, path: "/work/app")
    private let fake = FakeProjectChangesReader()

    private func makeModel(folderWatching: FolderWatching = .off) -> ProjectChangesModel {
        ProjectChangesModel(reader: fake.reader, folderWatching: folderWatching)
    }

    @Test func readsOnlyWhileThePanelShowsAndTheHostIsConnected() async throws {
        fake.changesByProjectPath[project.path] = .success(FakeProjectChangesReader.changes(["a.swift"]))
        let model = makeModel()
        let sshProject = ProjectLocation(host: .ssh("devbox"), path: "/srv/app")

        model.show(project, hostIsDisconnected: false)
        #expect(fake.changesReads.isEmpty)
        model.setShown(true)
        try await ProjectFilesWaiting.until { model.changes != nil }
        model.show(sshProject, hostIsDisconnected: true)
        model.refresh()

        #expect(fake.changesReads == [project.path])
        #expect(model.changes == nil)
        #expect(model.project == sshProject)
    }

    @Test func aClickedChangeShowsItsDiffAndStaysSelectedAcrossARefresh() async throws {
        fake.changesByProjectPath[project.path] = .success(FakeProjectChangesReader.changes(["a.swift", "b.swift"]))
        fake.diffsByPath["b.swift"] = ProjectFileDiff(lines: [.added("one")], isBinary: false, isTruncated: false)
        let model = makeModel()
        model.show(project, hostIsDisconnected: false)
        model.setShown(true)
        try await ProjectFilesWaiting.until { model.changes != nil }

        model.select(try #require(model.changes?.changes.last))
        try await ProjectFilesWaiting.until { model.diff != nil }
        fake.diffsByPath["b.swift"] = ProjectFileDiff(lines: [.added("one"), .added("two")], isBinary: false, isTruncated: false)
        model.refresh()
        try await ProjectFilesWaiting.until { model.diff?.lines.count == 2 }

        #expect(model.selectedChange?.path == "b.swift")
        #expect(fake.diffReads == ["b.swift", "b.swift"])
    }

    @Test func aCommittedChangeLeavesTheSelection() async throws {
        fake.changesByProjectPath[project.path] = .success(FakeProjectChangesReader.changes(["a.swift"]))
        fake.diffsByPath["a.swift"] = ProjectFileDiff(lines: [.added("one")], isBinary: false, isTruncated: false)
        let model = makeModel()
        model.show(project, hostIsDisconnected: false)
        model.setShown(true)
        try await ProjectFilesWaiting.until { model.changes != nil }
        model.select(try #require(model.changes?.changes.first))
        try await ProjectFilesWaiting.until { model.diff != nil }

        fake.changesByProjectPath[project.path] = .success(FakeProjectChangesReader.changes([]))
        model.refresh()
        try await ProjectFilesWaiting.until { model.changes?.changes.isEmpty == true }

        #expect(model.selectedChange == nil)
        #expect(model.diff == nil)
    }

    @Test func refreshesAskedForDuringAReadRunOnceAfterIt() async throws {
        fake.changesByProjectPath[project.path] = .success(FakeProjectChangesReader.changes(["a.swift"]))
        fake.holdsChanges = true
        let model = makeModel()
        model.show(project, hostIsDisconnected: false)
        model.setShown(true)
        try await ProjectFilesWaiting.until { fake.heldChangesCount == 1 }

        model.refresh()
        model.refresh()
        fake.releaseHeldChanges()
        try await ProjectFilesWaiting.until { fake.heldChangesCount == 1 }
        fake.holdsChanges = false
        fake.releaseHeldChanges()
        try await ProjectFilesWaiting.until { !model.isLoading }

        #expect(fake.changesReads == [project.path, project.path])
        #expect(model.changes != nil)
    }

    @Test func aFailureShowsInPlaceOfTheChanges() async throws {
        fake.changesByProjectPath[project.path] = .failure(.gitMissing(host: .thisMac))
        let model = makeModel()
        model.show(project, hostIsDisconnected: false)
        model.setShown(true)
        try await ProjectFilesWaiting.until { model.failure != nil }

        #expect(model.failure == .gitMissing(host: .thisMac))
        #expect(model.changes == nil)
    }

    @Test func aChangeOnThisMacReadsAgainUnlessOnlyABuildFolderOrGitsMonitorChanged() async throws {
        fake.changesByProjectPath[project.path] = .success(FakeProjectChangesReader.changes(["a.swift"]))
        let watching = FakeFolderWatching()
        let model = makeModel(folderWatching: watching.folderWatching)
        model.show(project, hostIsDisconnected: false)
        model.setShown(true)
        try await ProjectFilesWaiting.until { model.changes != nil }

        watching.reportChange(in: "/work/app/.build/debug")
        watching.reportChange(in: "/work/app/node_modules/pkg")
        watching.reportChange(in: "/work/app/.git/fsmonitor--daemon/cookies")
        watching.reportChange(in: "/work/app/.git/fsmonitor--daemon")
        try await Task.sleep(for: .milliseconds(50))
        #expect(fake.changesReads.count == 1)
        watching.reportChange(in: "/work/app/.git")
        try await ProjectFilesWaiting.until { fake.changesReads.count == 2 && !model.isLoading }
        watching.reportChange(in: "/work/app/Sources")
        try await ProjectFilesWaiting.until { fake.changesReads.count == 3 }

        model.setShown(false)
        #expect(watching.watchedRootPaths.isEmpty)
    }

    @Test func anSSHProjectIsNotWatched() async throws {
        let watching = FakeFolderWatching()
        let model = makeModel(folderWatching: watching.folderWatching)

        model.show(ProjectLocation(host: .ssh("devbox"), path: "/srv/app"), hostIsDisconnected: false)
        model.setShown(true)

        #expect(watching.watchedRootPaths.isEmpty)
    }
}
