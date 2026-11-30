import Foundation

enum ThisMacProjectFileNameSearch {
    private static let childResourceKeys: [URLResourceKey] = [.isDirectoryKey, .isSymbolicLinkKey]

    /// Paths are built from the opened path, so a project under a linked folder such as `/var` (really `/private/var`)
    /// keeps that path. Like `find`, it does not follow links into other folders.
    static func results(forFilesNamedLike query: String, in projectPath: String) throws -> ProjectFileNameSearchResults {
        var isFolder: ObjCBool = false
        guard FileManager.default.fileExists(atPath: projectPath, isDirectory: &isFolder), isFolder.boolValue else {
            throw ProjectFolderListingError.missingFolder(projectPath)
        }
        var matches: [ProjectFileEntry] = []
        var foldersToVisit = [projectPath]
        var nextFolderIndex = 0
        while nextFolderIndex < foldersToVisit.count, matches.count <= ProjectFileNameSearchResults.matchLimit {
            try Task.checkCancellation()
            let folderPath = foldersToVisit[nextFolderIndex]
            nextFolderIndex += 1
            for child in children(of: folderPath) {
                let childPath = ProjectFilePath.child(named: child.name, in: folderPath)
                if child.isFolder {
                    if !ProjectFileNameSearchResults.skippedFolderNames.contains(child.name) { foldersToVisit.append(childPath) }
                } else if ProjectFileNameSearchResults.nameMatches(child.name, query: query) {
                    matches.append(ProjectFileEntry(name: child.name, path: childPath, isFolder: false))
                    if matches.count > ProjectFileNameSearchResults.matchLimit { break }
                }
            }
        }
        return ProjectFileNameSearchResults(query: query, foundMatches: matches)
    }

    private static func children(of folderPath: String) -> [(name: String, isFolder: Bool)] {
        let childURLs =
            (try? FileManager.default.contentsOfDirectory(
                at: URL(fileURLWithPath: folderPath, isDirectory: true), includingPropertiesForKeys: childResourceKeys)) ?? []
        return
            childURLs
            .map { childURL in
                let values = try? childURL.resourceValues(forKeys: Set(childResourceKeys))
                return (childURL.lastPathComponent, values?.isDirectory == true && values?.isSymbolicLink != true)
            }
            .sorted { $0.name < $1.name }
    }
}
