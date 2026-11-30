import Foundation

/// An SSH host's file for Quick Look is copied into a folder of its own, keeping its name: Quick Look tells a file's
/// type by its extension.
struct ProjectFilePreviewLoader: Sendable {
    let content: @Sendable (_ file: ProjectFileReference) async throws -> ProjectFilePreviewContent

    init(content: @escaping @Sendable (_ file: ProjectFileReference) async throws -> ProjectFilePreviewContent) {
        self.content = content
    }

    init(
        remoteRunner: RemoteHostCommandRunner = RemoteHostCommandRunner(cancelsWithTask: true),
        copiesFolder: URL = ProjectFilePreviewLoader.remoteCopiesFolder
    ) {
        content = { file in
            try await ProjectFileBackgroundWork.run {
                try Self.content(of: file, copiesFolder: copiesFolder) { path, byteLimit in
                    switch file.host {
                    case .thisMac:
                        try ThisMacProjectFileReading.bytes(of: path, upTo: byteLimit)
                    case .ssh(let destination):
                        try RemoteProjectFileReading.bytes(of: path, upTo: byteLimit, on: destination, runner: remoteRunner)
                    }
                }
            }
        }
    }

    static let remoteCopiesFolder = FileManager.default.temporaryDirectory
        .appendingPathComponent("JustSessions File Previews", isDirectory: true)

    static func content(
        of file: ProjectFileReference,
        copiesFolder: URL,
        readBytes: (_ path: String, _ byteLimit: Int) throws -> ProjectFileBytes
    ) throws -> ProjectFilePreviewContent {
        let leadingBytes = try readBytes(file.path, ProjectFilePreviewContent.textByteLimit)
        switch ProjectFilePreviewKind.kind(ofFileNamed: file.name, leadingBytes: leadingBytes.data) {
        case .markdown:
            let text = String(decoding: leadingBytes.data, as: UTF8.self)
            return .markdown(PreparedTranscriptMarkdown(text: text), isTruncated: !leadingBytes.isWhole)
        case .text:
            return .text(String(decoding: leadingBytes.data, as: UTF8.self), isTruncated: !leadingBytes.isWhole)
        case .quickLook:
            if let fileURL = file.fileURLOnThisMac { return .quickLook(fileURL) }
            guard leadingBytes.byteCount <= ProjectFilePreviewContent.remoteQuickLookByteLimit else {
                return .tooLargeToCopy(byteCount: leadingBytes.byteCount)
            }
            let wholeFile =
                leadingBytes.isWhole ? leadingBytes : try readBytes(file.path, ProjectFilePreviewContent.remoteQuickLookByteLimit)
            return .quickLook(try copy(wholeFile.data, named: file.name, into: copiesFolder))
        }
    }

    private static func copy(_ data: Data, named name: String, into copiesFolder: URL) throws -> URL {
        let folder = copiesFolder.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let copyURL = folder.appendingPathComponent(name)
        try data.write(to: copyURL)
        return copyURL
    }

    static func removeCopy(_ content: ProjectFilePreviewContent?, copiesFolder: URL = remoteCopiesFolder) {
        guard case .quickLook(let url) = content else { return }
        let folder = url.deletingLastPathComponent()
        guard folder.deletingLastPathComponent().standardizedFileURL == copiesFolder.standardizedFileURL else { return }
        try? FileManager.default.removeItem(at: folder)
    }
}
