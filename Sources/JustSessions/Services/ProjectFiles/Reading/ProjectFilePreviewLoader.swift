import Foundation
import SyntaxTint
import UniformTypeIdentifiers

/// An SSH host's image, audio, video, or file for Quick Look is copied into a folder of its own, keeping its name: Quick
/// Look tells a file's type by its extension.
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
        let kind = ProjectFilePreviewKind.kind(ofFileNamed: file.name, leadingBytes: leadingBytes.data)
        switch kind {
        case .markdown:
            let text = String(decoding: leadingBytes.data, as: UTF8.self)
            return .markdown(PreparedTranscriptMarkdown(text: text), source: text, isTruncated: !leadingBytes.isWhole)
        case .text:
            let text = String(decoding: leadingBytes.data, as: UTF8.self)
            return textContent(text, fileName: file.name, isTruncated: !leadingBytes.isWhole)
        case .image, .media, .quickLook:
            let fileURL: URL
            if let fileURLOnThisMac = file.fileURLOnThisMac {
                fileURL = fileURLOnThisMac
            } else {
                guard leadingBytes.byteCount <= ProjectFilePreviewContent.remoteCopyByteLimit else {
                    return .tooLargeToCopy(byteCount: leadingBytes.byteCount)
                }
                let wholeFile =
                    leadingBytes.isWhole ? leadingBytes : try readBytes(file.path, ProjectFilePreviewContent.remoteCopyByteLimit)
                fileURL = try copy(wholeFile.data, named: file.name, into: copiesFolder)
            }
            switch kind {
            case .image: return .image(fileURL)
            case .media:
                let modificationDate = file.fileURLOnThisMac.flatMap {
                    try? $0.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate
                }
                return .media(
                    ProjectFileMedia(fileURL: fileURL, isAudioOnly: Self.isAudioOnly(file.name), modificationDate: modificationDate))
            default: return .quickLook(fileURL)
            }
        }
    }

    private static func textContent(_ text: String, fileName: String, isTruncated: Bool) -> ProjectFilePreviewContent {
        let firstLine = String(text.prefix { !$0.isNewline })
        guard let language = SyntaxLanguage.forFile(named: fileName, firstLine: firstLine) else {
            return .text(text, isTruncated: isTruncated)
        }
        return .code(ProjectFileCode(text: text, tokens: language.tokens(in: text)), isTruncated: isTruncated)
    }

    private static func isAudioOnly(_ name: String) -> Bool {
        UTType(filenameExtension: (name as NSString).pathExtension)?.conforms(to: .audio) == true
    }

    private static func copy(_ data: Data, named name: String, into copiesFolder: URL) throws -> URL {
        let folder = copiesFolder.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let copyURL = folder.appendingPathComponent(name)
        try data.write(to: copyURL)
        return copyURL
    }

    static func removeCopy(_ content: ProjectFilePreviewContent?, copiesFolder: URL = remoteCopiesFolder) {
        guard let url = content?.wholeFileURL else { return }
        let folder = url.deletingLastPathComponent()
        guard folder.deletingLastPathComponent().standardizedFileURL == copiesFolder.standardizedFileURL else { return }
        try? FileManager.default.removeItem(at: folder)
    }
}
