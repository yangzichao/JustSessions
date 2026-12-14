import Foundation
import Observation

@MainActor
@Observable
final class ProjectChangesModel {
    private(set) var project: ProjectLocation?
    private(set) var changes: ProjectChanges?
    private(set) var failure: ProjectChangesError?
    private(set) var isLoading = false
    private(set) var isShown = false
    private(set) var isHostDisconnected = false
    private(set) var selectedChange: ProjectChange?
    private(set) var diff: ProjectFileDiff?
    private(set) var diffFailure: String?

    @ObservationIgnored private let reader: ProjectChangesReader
    @ObservationIgnored private let folderWatching: FolderWatching
    @ObservationIgnored private var loadTask: Task<Void, Never>?
    @ObservationIgnored private var refreshesAgainAfterLoad = false
    @ObservationIgnored private var diffTask: Task<Void, Never>?
    @ObservationIgnored private var projectWatch: (any FolderWatch)?

    init(reader: ProjectChangesReader = ProjectChangesReader(), folderWatching: FolderWatching = .fileSystemEvents) {
        self.reader = reader
        self.folderWatching = folderWatching
    }

    func show(_ location: ProjectLocation, hostIsDisconnected: Bool) {
        guard location != project else { return }
        cancelLoads()
        project = location
        changes = nil
        failure = nil
        clearSelection()
        isHostDisconnected = hostIsDisconnected
        updateWatching()
        refresh()
    }

    func makeHiddenCopy() -> ProjectChangesModel {
        let copy = ProjectChangesModel(reader: reader, folderWatching: folderWatching)
        copy.project = project
        copy.changes = changes
        copy.failure = failure
        copy.isHostDisconnected = isHostDisconnected
        copy.selectedChange = selectedChange
        copy.diff = diff
        copy.diffFailure = diffFailure
        return copy
    }

    func setShown(_ isShown: Bool) {
        guard isShown != self.isShown else { return }
        self.isShown = isShown
        updateWatching()
        if isShown { refresh() }
    }

    func setHostDisconnected(_ isDisconnected: Bool) {
        guard isDisconnected != isHostDisconnected else { return }
        isHostDisconnected = isDisconnected
        if isDisconnected { cancelLoads() } else { refresh() }
    }

    func refresh() {
        guard let project, canRead else { return }
        guard loadTask == nil else {
            refreshesAgainAfterLoad = true
            return
        }
        isLoading = true
        loadTask = Task { [reader] in
            let result: Result<ProjectChanges, ProjectChangesError>
            do {
                result = .success(try await reader.changes(project.path, project.host))
            } catch {
                result = .failure(error as? ProjectChangesError ?? .failed(output: error.localizedDescription))
            }
            guard !Task.isCancelled, project == self.project else { return }
            finishLoading(with: result)
        }
    }

    func select(_ change: ProjectChange) {
        guard change != selectedChange else { return }
        selectedChange = change
        diff = nil
        diffFailure = nil
        loadDiff()
    }

    func clearSelection() {
        diffTask?.cancel()
        diffTask = nil
        selectedChange = nil
        diff = nil
        diffFailure = nil
    }

    func reloadDiff() {
        if diff == nil { diffFailure = nil }
        loadDiff()
    }

    private var canRead: Bool {
        project != nil && isShown && !isHostDisconnected
    }

    private func finishLoading(with result: Result<ProjectChanges, ProjectChangesError>) {
        loadTask = nil
        isLoading = false
        switch result {
        case .success(let loaded):
            changes = loaded
            failure = nil
            followSelection(into: loaded)
        case .failure(let error):
            changes = nil
            failure = error
            clearSelection()
        }
        if refreshesAgainAfterLoad {
            refreshesAgainAfterLoad = false
            refresh()
        }
    }

    private func followSelection(into loaded: ProjectChanges) {
        guard let selectedChange else { return }
        guard let current = loaded.changes.first(where: { $0.path == selectedChange.path }) else {
            clearSelection()
            return
        }
        self.selectedChange = current
        loadDiff()
    }

    private func loadDiff() {
        diffTask?.cancel()
        guard let project, let change = selectedChange, let repositoryPath = changes?.repositoryPath, canRead else { return }
        diffTask = Task { [reader] in
            let result: Result<ProjectFileDiff, any Error>
            do {
                result = .success(try await reader.diff(change, repositoryPath, project.host))
            } catch {
                result = .failure(error)
            }
            guard !Task.isCancelled, project == self.project, change.path == self.selectedChange?.path else { return }
            diffTask = nil
            switch result {
            case .success(let loaded):
                diff = loaded
                diffFailure = nil
            case .failure(let error):
                diff = nil
                diffFailure = error.localizedDescription
            }
        }
    }

    private func cancelLoads() {
        loadTask?.cancel()
        loadTask = nil
        refreshesAgainAfterLoad = false
        isLoading = false
        diffTask?.cancel()
        diffTask = nil
    }

    private func updateWatching() {
        guard isShown, let project, project.host == .thisMac else {
            projectWatch?.stop()
            projectWatch = nil
            return
        }
        guard projectWatch?.rootPath != project.path else { return }
        projectWatch?.stop()
        projectWatch = folderWatching.start(project.path) { [weak self] changes in
            guard Self.mayChangeTheStatus(changes) else { return }
            self?.refresh()
        }
    }

    nonisolated static func mayChangeTheStatus(_ changes: FolderChangeWatcher.Changes) -> Bool {
        changes.mayHaveMissedChanges || changes.folderPaths.contains(where: mayChangeTheStatus(inFolder:))
    }

    /// With `core.fsmonitor` on, every `git status` writes a cookie in `.git/fsmonitor--daemon/cookies`.
    private nonisolated static func mayChangeTheStatus(inFolder folderPath: String) -> Bool {
        let gitMonitorFolder = "/.git/fsmonitor--daemon"
        if folderPath.hasSuffix(gitMonitorFolder) || folderPath.contains(gitMonitorFolder + "/") { return false }
        return folderPath.split(separator: "/").allSatisfy {
            !ProjectFileNameSearchResults.skippedFolderNames.contains(String($0)) || $0 == ".git"
        }
    }
}
