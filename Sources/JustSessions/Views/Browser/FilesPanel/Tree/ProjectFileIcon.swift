import UniformTypeIdentifiers

enum ProjectFileIcon {
    static func systemImage(for entry: ProjectFileEntry, isExpanded: Bool) -> String {
        if entry.isFolder { return isExpanded ? "folder.fill" : "folder" }
        return systemImage(forFileNamed: entry.name)
    }

    static func systemImage(forFileNamed name: String) -> String {
        let fileExtension = (name as NSString).pathExtension.lowercased()
        if ProjectFilePreviewKind.markdownExtensions.contains(fileExtension) { return "doc.richtext" }
        guard let type = UTType(filenameExtension: fileExtension) else { return "doc" }
        if type.conforms(to: .image) { return "photo" }
        if type.conforms(to: .pdf) { return "doc.text.image" }
        if type.conforms(to: .audiovisualContent) { return "film" }
        if type.conforms(to: .archive) { return "doc.zipper" }
        if type.conforms(to: .sourceCode) || type.conforms(to: .json) || type.conforms(to: .xml) {
            return "chevron.left.forwardslash.chevron.right"
        }
        if type.conforms(to: .text) { return "doc.text" }
        return "doc"
    }
}
