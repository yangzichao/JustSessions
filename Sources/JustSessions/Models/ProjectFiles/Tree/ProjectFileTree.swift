import Foundation

struct ProjectFileTree: Equatable {
    struct Row: Identifiable, Equatable {
        let entry: ProjectFileEntry
        let depth: Int
        let isExpanded: Bool

        var id: String { entry.path }
    }

    let rootPath: String
    private(set) var childrenByFolder: [String: [ProjectFileEntry]] = [:]
    private(set) var expandedFolders: Set<String> = []

    init(rootPath: String) {
        self.rootPath = rootPath
    }

    var rows: [Row] {
        var rows: [Row] = []
        appendRows(inFolder: rootPath, depth: 0, to: &rows)
        return rows
    }

    var hasListedRoot: Bool { childrenByFolder[rootPath] != nil }

    var isRootEmpty: Bool { childrenByFolder[rootPath]?.isEmpty == true }

    var shownFolders: [String] {
        [rootPath] + rows.filter { $0.entry.isFolder && $0.isExpanded }.map(\.entry.path)
    }

    func isExpanded(_ folderPath: String) -> Bool {
        expandedFolders.contains(folderPath)
    }

    func hasListing(of folderPath: String) -> Bool {
        childrenByFolder[folderPath] != nil
    }

    mutating func setChildren(_ entries: [ProjectFileEntry], of folderPath: String) {
        let listed = ProjectFileListingRules.listed(entries)
        let listedFolderPaths = Set(listed.filter(\.isFolder).map(\.path))
        let removedFolderPaths = (childrenByFolder[folderPath] ?? []).filter { $0.isFolder && !listedFolderPaths.contains($0.path) }
            .map(\.path)
        for removedFolderPath in removedFolderPaths { forgetFolder(removedFolderPath) }
        childrenByFolder[folderPath] = listed
    }

    mutating func expandFolders(leadingTo path: String) -> [String] {
        let rootPrefix = rootPath.hasSuffix("/") ? rootPath : rootPath + "/"
        guard path.hasPrefix(rootPrefix) else { return [] }
        var folders: [String] = []
        var folder = ProjectFilePath.parent(of: path)
        while folder != rootPath, folder.hasPrefix(rootPrefix) {
            folders.insert(folder, at: 0)
            folder = ProjectFilePath.parent(of: folder)
        }
        expandedFolders.formUnion(folders)
        return folders
    }

    mutating func toggle(_ folderPath: String) {
        if expandedFolders.remove(folderPath) == nil { expandedFolders.insert(folderPath) }
    }

    private mutating func forgetFolder(_ folderPath: String) {
        let descendantPrefix = folderPath + "/"
        expandedFolders = expandedFolders.filter { $0 != folderPath && !$0.hasPrefix(descendantPrefix) }
        childrenByFolder = childrenByFolder.filter { $0.key != folderPath && !$0.key.hasPrefix(descendantPrefix) }
    }

    private func appendRows(inFolder folderPath: String, depth: Int, to rows: inout [Row]) {
        for entry in childrenByFolder[folderPath] ?? [] {
            let isExpanded = entry.isFolder && expandedFolders.contains(entry.path)
            rows.append(Row(entry: entry, depth: depth, isExpanded: isExpanded))
            if isExpanded { appendRows(inFolder: entry.path, depth: depth + 1, to: &rows) }
        }
    }
}
