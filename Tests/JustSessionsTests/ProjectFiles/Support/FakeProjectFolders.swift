import Foundation

@testable import JustSessions

final class FakeProjectFolders: @unchecked Sendable {
    private let lock = NSLock()
    private var childrenByFolder: [String: [ProjectFileEntry]]
    private var unreadableFolders: Set<String> = []
    private var heldFolders: [String: [CheckedContinuation<Void, Never>]] = [:]
    private var foldersToHold: Set<String> = []
    private var recordedRequests: [String] = []
    private var answeredCount = 0

    init(_ childrenByFolder: [String: [ProjectFileEntry]]) {
        self.childrenByFolder = childrenByFolder
    }

    var requests: [String] { lock.withLock { recordedRequests } }

    var answeredRequestCount: Int { lock.withLock { answeredCount } }

    func makeUnreadable(_ folderPath: String) {
        lock.withLock { _ = unreadableFolders.insert(folderPath) }
    }

    func hold(_ folderPath: String) {
        lock.withLock { _ = foldersToHold.insert(folderPath) }
    }

    func release(_ folderPath: String) {
        let waiting = lock.withLock {
            foldersToHold.remove(folderPath)
            return heldFolders.removeValue(forKey: folderPath) ?? []
        }
        for continuation in waiting { continuation.resume() }
    }

    var lister: ProjectFolderLister {
        ProjectFolderLister { folderPath, _ in
            await self.waitIfHeld(folderPath)
            return try self.answer(folderPath)
        }
    }

    private func waitIfHeld(_ folderPath: String) async {
        await withCheckedContinuation { continuation in
            let isHeld = lock.withLock {
                recordedRequests.append(folderPath)
                guard foldersToHold.contains(folderPath) else { return false }
                heldFolders[folderPath, default: []].append(continuation)
                return true
            }
            if !isHeld { continuation.resume() }
        }
    }

    private func answer(_ folderPath: String) throws -> [ProjectFileEntry] {
        try lock.withLock {
            answeredCount += 1
            if unreadableFolders.contains(folderPath) { throw ProjectFolderListingError.noPermission(folderPath) }
            return childrenByFolder[folderPath] ?? []
        }
    }
}
