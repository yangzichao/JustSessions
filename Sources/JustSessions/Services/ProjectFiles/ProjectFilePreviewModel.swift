import Foundation
import Observation

@MainActor
@Observable
final class ProjectFilePreviewModel {
    private(set) var file: ProjectFileReference?
    private(set) var content: ProjectFilePreviewContent?
    private(set) var failure: String?
    private(set) var isLoading = false
    /// Counts reads of the same file, so Quick Look draws a file that changed under the same URL again.
    private(set) var readCount = 0

    @ObservationIgnored private let loader: ProjectFilePreviewLoader
    @ObservationIgnored private let folderWatching: FolderWatching
    @ObservationIgnored private var loadTask: Task<Void, Never>?
    @ObservationIgnored private var parentFolderWatch: (any FolderWatch)?

    init(loader: ProjectFilePreviewLoader = ProjectFilePreviewLoader(), folderWatching: FolderWatching = .fileSystemEvents) {
        self.loader = loader
        self.folderWatching = folderWatching
    }

    func show(_ file: ProjectFileReference) {
        guard file != self.file else { return }
        replaceContent(with: nil)
        self.file = file
        failure = nil
        readCount = 0
        watch(file)
        load()
    }

    func clear() {
        loadTask?.cancel()
        loadTask = nil
        stopWatching()
        replaceContent(with: nil)
        file = nil
        failure = nil
        isLoading = false
    }

    func reload() {
        guard file != nil else { return }
        load()
    }

    func readAgainIfText() {
        guard file != nil, content?.isText != false else { return }
        load()
    }

    func makePausedCopy() -> ProjectFilePreviewModel {
        let copy = ProjectFilePreviewModel(loader: loader, folderWatching: folderWatching)
        copy.file = file
        copy.failure = failure
        if !holdsACopyFromAHost { copy.content = content }
        return copy
    }

    func pause() {
        loadTask?.cancel()
        loadTask = nil
        isLoading = false
        stopWatching()
    }

    func resume(hostIsDisconnected: Bool) {
        guard let file else { return }
        watch(file)
        guard !hostIsDisconnected, !holdsACopyFromAHost else { return }
        load()
    }

    private var holdsACopyFromAHost: Bool {
        file?.host != .thisMac && content?.wholeFileURL != nil
    }

    private func load() {
        guard let file else { return }
        loadTask?.cancel()
        isLoading = true
        loadTask = Task { [loader] in
            let result: Result<ProjectFilePreviewContent, any Error>
            do {
                result = .success(try await loader.content(file))
            } catch {
                result = .failure(error)
            }
            guard !Task.isCancelled, file == self.file else {
                if case .success(let content) = result { ProjectFilePreviewLoader.removeCopy(content) }
                return
            }
            self.finishLoading(with: result)
        }
    }

    private func finishLoading(with result: Result<ProjectFilePreviewContent, any Error>) {
        loadTask = nil
        isLoading = false
        readCount += 1
        switch result {
        case .success(let newContent):
            failure = nil
            if newContent != content { replaceContent(with: newContent) }
        case .failure(let error):
            failure = error.localizedDescription
            replaceContent(with: nil)
        }
    }

    private func replaceContent(with newContent: ProjectFilePreviewContent?) {
        ProjectFilePreviewLoader.removeCopy(content)
        content = newContent
    }

    private func stopWatching() {
        parentFolderWatch?.stop()
        parentFolderWatch = nil
    }

    private func watch(_ file: ProjectFileReference) {
        stopWatching()
        guard file.host == .thisMac else { return }
        let parentFolder = ProjectFilePath.parent(of: file.path)
        parentFolderWatch = folderWatching.start(parentFolder) { [weak self] changes in
            guard changes.mayHaveMissedChanges || changes.folderPaths.contains(parentFolder) else { return }
            self?.reload()
        }
    }
}
