enum FilesPanelTabItem: Hashable {
    case files
    case changes
    case file(ProjectFileReference)

    var file: ProjectFileReference? {
        if case .file(let file) = self { file } else { nil }
    }
}
