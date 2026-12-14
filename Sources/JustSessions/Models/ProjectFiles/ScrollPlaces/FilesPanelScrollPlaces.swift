@MainActor
final class FilesPanelScrollPlaces {
    enum Content: Hashable {
        case fileList
        case file(ProjectFileReference)
        case changesList
        case diff(changePath: String)
    }

    private(set) var placesByContent: [Content: FilesPanelScrollPlace]

    init(_ placesByContent: [Content: FilesPanelScrollPlace] = [:]) {
        self.placesByContent = placesByContent
    }

    subscript(content: Content) -> FilesPanelScrollPlace? {
        get { placesByContent[content] }
        set { placesByContent[content] = newValue }
    }

    func forgetFiles(otherThan openFiles: Set<ProjectFileReference>) {
        placesByContent = placesByContent.filter { content, _ in
            if case .file(let file) = content { openFiles.contains(file) } else { true }
        }
    }

    func forgetAll() {
        placesByContent = [:]
    }
}
