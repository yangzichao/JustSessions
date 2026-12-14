import Foundation
import Observation

@MainActor
@Observable
final class ProjectFileBrowser {
    private(set) var project: ProjectLocation?
    private(set) var tree: ProjectFileTree?
    private(set) var loadingFolders: Set<String> = []
    private(set) var failures: [String: String] = [:]
    private(set) var isShown = false
    private(set) var isHostDisconnected = false

    @ObservationIgnored private let lister: ProjectFolderLister
    @ObservationIgnored private let folderWatching: FolderWatching
    @ObservationIgnored private var loadTasks: [String: Task<Void, Never>] = [:]
    @ObservationIgnored private var projectWatch: (any FolderWatch)?

    init(lister: ProjectFolderLister = ProjectFolderLister(), folderWatching: FolderWatching = .fileSystemEvents) {
        self.lister = lister
        self.folderWatching = folderWatching
    }

    var rootFailure: String? {
        tree.flatMap { failures[$0.rootPath] }
    }

    var isLoadingRoot: Bool {
        guard let tree else { return false }
        return !tree.hasListedRoot && loadingFolders.contains(tree.rootPath)
    }

    func show(_ location: ProjectLocation, hostIsDisconnected: Bool) {
        guard location != project else { return }
        cancelLoads()
        project = location
        tree = ProjectFileTree(rootPath: location.path)
        failures = [:]
        isHostDisconnected = hostIsDisconnected
        updateWatching()
        if canList { load(location.path) }
    }

    func makeHiddenCopy() -> ProjectFileBrowser {
        let copy = ProjectFileBrowser(lister: lister, folderWatching: folderWatching)
        copy.project = project
        copy.tree = tree
        copy.failures = failures
        copy.isHostDisconnected = isHostDisconnected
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

    func toggleFolder(_ folderPath: String) {
        guard var tree else { return }
        tree.toggle(folderPath)
        self.tree = tree
        if tree.isExpanded(folderPath), canList { load(folderPath) }
    }

    func reveal(_ filePath: String) {
        guard var tree else { return }
        let folders = tree.expandFolders(leadingTo: filePath)
        self.tree = tree
        guard canList else { return }
        for folderPath in folders where !tree.hasListing(of: folderPath) { load(folderPath) }
    }

    func refresh() {
        guard let tree, canList else { return }
        for folderPath in tree.shownFolders { load(folderPath) }
    }

    private var canList: Bool {
        project != nil && isShown && !isHostDisconnected
    }

    private func load(_ folderPath: String) {
        guard let project else { return }
        loadTasks[folderPath]?.cancel()
        loadingFolders.insert(folderPath)
        loadTasks[folderPath] = Task { [lister] in
            let result: Result<[ProjectFileEntry], any Error>
            do {
                result = .success(try await lister.children(folderPath, project.host))
            } catch {
                result = .failure(error)
            }
            guard !Task.isCancelled, project == self.project else { return }
            self.finishLoading(folderPath, with: result)
        }
    }

    private func finishLoading(_ folderPath: String, with result: Result<[ProjectFileEntry], any Error>) {
        loadTasks[folderPath] = nil
        loadingFolders.remove(folderPath)
        switch result {
        case .success(let entries):
            failures[folderPath] = nil
            tree?.setChildren(entries, of: folderPath)
        case .failure(let error):
            failures[folderPath] = error.localizedDescription
        }
    }

    private func cancelLoads() {
        for task in loadTasks.values { task.cancel() }
        loadTasks = [:]
        loadingFolders = []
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
            self?.reloadFolders(after: changes)
        }
    }

    private func reloadFolders(after changes: FolderChangeWatcher.Changes) {
        guard let tree, canList else { return }
        let listedFolders = [tree.rootPath] + tree.expandedFolders.filter(tree.hasListing(of:))
        for folderPath in listedFolders where changes.mayHaveMissedChanges || changes.folderPaths.contains(folderPath) {
            load(folderPath)
        }
    }
}
