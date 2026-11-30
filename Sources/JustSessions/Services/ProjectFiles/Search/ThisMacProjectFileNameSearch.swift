import Foundation

enum ThisMacProjectFileNameSearch {
    /// Walks the folder by relative path, so a project under a linked folder such as `/var` (really `/private/var`)
    /// keeps the path it was opened with. Like `find`, it does not follow links into other folders.
    static func results(forFilesNamedLike query: String, in projectPath: String) throws -> ProjectFileNameSearchResults {
        var isFolder: ObjCBool = false
        guard FileManager.default.fileExists(atPath: projectPath, isDirectory: &isFolder), isFolder.boolValue,
            let enumerator = FileManager.default.enumerator(atPath: projectPath)
        else { throw ProjectFolderListingError.missingFolder(projectPath) }
        var matches: [ProjectFileEntry] = []
        var visitedCount = 0
        while matches.count <= ProjectFileNameSearchResults.matchLimit, let relativePath = enumerator.nextObject() as? String {
            visitedCount += 1
            if visitedCount.isMultiple(of: 1_000) { try Task.checkCancellation() }
            let name = (relativePath as NSString).lastPathComponent
            if enumerator.fileAttributes?[.type] as? FileAttributeType == .typeDirectory {
                if ProjectFileNameSearchResults.skippedFolderNames.contains(name) { enumerator.skipDescendants() }
                continue
            }
            guard ProjectFileNameSearchResults.nameMatches(name, query: query) else { continue }
            matches.append(
                ProjectFileEntry(name: name, path: ProjectFilePath.child(named: relativePath, in: projectPath), isFolder: false))
        }
        return ProjectFileNameSearchResults(query: query, foundMatches: matches)
    }
}
