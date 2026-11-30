import Foundation

struct ProjectFileEntry: Identifiable, Hashable, Sendable {
    let name: String
    let path: String
    let isFolder: Bool

    var id: String { path }

    init(name: String, path: String, isFolder: Bool) {
        self.name = name
        self.path = path
        self.isFolder = isFolder
    }

    init(name: String, inFolder folderPath: String, isFolder: Bool) {
        self.init(name: name, path: ProjectFilePath.child(named: name, in: folderPath), isFolder: isFolder)
    }
}

enum ProjectFilePath {
    static func child(named name: String, in folderPath: String) -> String {
        folderPath.hasSuffix("/") ? folderPath + name : folderPath + "/" + name
    }

    static func parent(of path: String) -> String {
        let parent = (path as NSString).deletingLastPathComponent
        return parent.isEmpty ? "/" : parent
    }

    static func relative(_ path: String, toProject projectPath: String) -> String {
        let projectPrefix = projectPath.hasSuffix("/") ? projectPath : projectPath + "/"
        return path.hasPrefix(projectPrefix) ? String(path.dropFirst(projectPrefix.count)) : path
    }
}
