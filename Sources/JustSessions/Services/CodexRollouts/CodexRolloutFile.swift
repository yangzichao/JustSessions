import Foundation

enum CodexRolloutFile {
    private static let compressionExtension = "zst"

    static func isCompressed(_ file: URL) -> Bool {
        file.lastPathComponent.hasSuffix(CodexRolloutFileName.compressedSuffix)
    }

    static func plainForm(of file: URL) -> URL {
        isCompressed(file) ? file.deletingPathExtension() : file
    }

    static func compressedForm(of file: URL) -> URL {
        isCompressed(file) ? file : file.appendingPathExtension(compressionExtension)
    }

    /// Codex compresses a rollout in the background and makes it plain again to write to it, so a path found earlier may
    /// name the form that is gone. While both exist, Codex reads the plain one.
    static func current(for file: URL) -> URL {
        let plain = plainForm(of: file)
        if FileManager.default.fileExists(atPath: plain.path) { return plain }
        let compressed = compressedForm(of: file)
        return FileManager.default.fileExists(atPath: compressed.path) ? compressed : file
    }

    static func bothForms(of file: URL) -> [URL] { [plainForm(of: file), compressedForm(of: file)] }

    static func existsInEitherForm(_ file: URL) -> Bool {
        bothForms(of: file).contains { FileManager.default.fileExists(atPath: $0.path) }
    }
}

extension Conversation {
    var currentSourceFile: URL {
        provider == .codex ? CodexRolloutFile.current(for: sourceFile) : sourceFile
    }

    var transcriptKey: String {
        id + "|" + (provider == .codex ? CodexRolloutFile.plainForm(of: sourceFile) : sourceFile).path
    }
}
