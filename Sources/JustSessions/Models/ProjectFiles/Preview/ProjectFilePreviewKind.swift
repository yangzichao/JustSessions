import Foundation
import UniformTypeIdentifiers

enum ProjectFilePreviewKind: Equatable, Sendable {
    case markdown
    case text
    case image
    case quickLook

    /// Git's test for a binary file: a zero byte among the first 8,000.
    static let binarySniffByteCount = 8_000
    static let markdownExtensions: Set<String> = ["md", "markdown", "mdown", "mkd", "mkdn"]

    /// Text formats Quick Look draws as what they show rather than as their source.
    private static let typesDrawnByQuickLook: [UTType] = [.rtf, .rtfd, .flatRTFD, .pdf]

    static func kind(ofFileNamed name: String, leadingBytes: Data) -> Self {
        let fileExtension = (name as NSString).pathExtension.lowercased()
        if let type = UTType(filenameExtension: fileExtension), type.conforms(to: .image) { return .image }
        if leadingBytes.prefix(binarySniffByteCount).contains(0) { return .quickLook }
        if markdownExtensions.contains(fileExtension) { return .markdown }
        if let type = UTType(filenameExtension: fileExtension), typesDrawnByQuickLook.contains(where: type.conforms(to:)) {
            return .quickLook
        }
        return .text
    }
}
