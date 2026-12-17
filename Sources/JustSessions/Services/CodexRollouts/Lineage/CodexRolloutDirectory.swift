import Foundation
import os

final class CodexRolloutDirectory: Sendable {
    private static let sessionsFolderName = "sessions"
    private static let archivedSessionsFolderName = "archived_sessions"

    let codexDirectory: URL
    let sessionFiles: [URL]
    private let sessionFilesByRolloutID: [String: URL]
    private let archivedFilesByRolloutID = OSAllocatedUnfairLock<[String: URL]?>(initialState: nil)

    var sessionsDirectory: URL { Self.sessionsDirectory(in: codexDirectory) }

    init(codexDirectory: URL, checkCancellation: () throws -> Void) rethrows {
        self.codexDirectory = codexDirectory
        sessionFiles = try Self.rolloutFiles(in: Self.sessionsDirectory(in: codexDirectory), checkCancellation: checkCancellation)
        sessionFilesByRolloutID = Self.filesByRolloutID(sessionFiles)
    }

    convenience init?(containing rolloutFile: URL) {
        var folder = rolloutFile.deletingLastPathComponent()
        while folder.path != "/", ![Self.sessionsFolderName, Self.archivedSessionsFolderName].contains(folder.lastPathComponent) {
            folder.deleteLastPathComponent()
        }
        guard folder.path != "/" else { return nil }
        self.init(codexDirectory: folder.deletingLastPathComponent(), checkCancellation: {})
    }

    static func sessionsDirectory(in codexDirectory: URL) -> URL {
        codexDirectory.appendingPathComponent(sessionsFolderName)
    }

    func file(ofRolloutID rolloutID: String) -> URL? {
        let rolloutID = rolloutID.lowercased()
        return sessionFilesByRolloutID[rolloutID] ?? archivedFiles()[rolloutID]
    }

    /// Codex refuses to delete a thread that another one continues or is attached to, without saying so.
    func hasFork(ofThreadID threadID: String) -> Bool {
        let namedFiles = (sessionFiles + archivedFiles().values).compactMap { file in
            CodexRolloutFileName(file.lastPathComponent).map { (file: file, name: $0) }
        }
        let ownRolloutIDs = Set(
            namedFiles.filter { $0.name.threadID.caseInsensitiveCompare(threadID) == .orderedSame }.map { $0.name.rolloutID.lowercased() })
        return namedFiles.contains { file, name in
            guard !ownRolloutIDs.contains(name.rolloutID.lowercased()), let head = CodexRolloutHead(file: file) else { return false }
            return head.attachedToThreadID?.caseInsensitiveCompare(threadID) == .orderedSame
                || head.historyBase.map { ownRolloutIDs.contains($0.rolloutID.lowercased()) } == true
        }
    }

    private func archivedFiles() -> [String: URL] {
        archivedFilesByRolloutID.withLock { archivedFiles in
            let files =
                archivedFiles
                ?? Self.filesByRolloutID(
                    Self.rolloutFiles(in: codexDirectory.appendingPathComponent(Self.archivedSessionsFolderName), checkCancellation: {}))
            archivedFiles = files
            return files
        }
    }

    func files(ofThreadID threadID: String) -> [URL] {
        sessionFiles.filter { file in
            CodexRolloutFileName(file.lastPathComponent)?.threadID.caseInsensitiveCompare(threadID) == .orderedSame
        }
    }

    private static func filesByRolloutID(_ files: [URL]) -> [String: URL] {
        Dictionary(
            files.compactMap { file in
                CodexRolloutFileName(file.lastPathComponent).map { ($0.rolloutID.lowercased(), file) }
            }, uniquingKeysWith: { first, _ in first })
    }

    private static func rolloutFiles(in directory: URL, checkCancellation: () throws -> Void) rethrows -> [URL] {
        guard
            let enumerator = FileManager.default.enumerator(
                at: directory,
                includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey, .isRegularFileKey],
                options: [.skipsHiddenFiles]
            )
        else { return [] }
        var files: [URL] = []
        for case let file as URL in enumerator where CodexRolloutFileName.isRollout(file.lastPathComponent) {
            try checkCancellation()
            if file.isPlainFileNotLinkOrPipe { files.append(file) }
        }
        let plainPaths = Set(files.lazy.filter { !CodexRolloutFile.isCompressed($0) }.map(\.path))
        return files.filter { !CodexRolloutFile.isCompressed($0) || !plainPaths.contains(CodexRolloutFile.plainForm(of: $0).path) }
    }
}
