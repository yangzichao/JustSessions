import Foundation

enum ThisMacProjectFolderListing {
    static func children(of folderPath: String) throws -> [ProjectFileEntry] {
        let folderURL = URL(fileURLWithPath: folderPath, isDirectory: true)
        let urls: [URL]
        do {
            urls = try FileManager.default.contentsOfDirectory(
                at: folderURL, includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey], options: [])
        } catch CocoaError.fileReadNoSuchFile {
            throw ProjectFolderListingError.missingFolder(folderPath)
        } catch CocoaError.fileReadNoPermission {
            throw ProjectFolderListingError.noPermission(folderPath)
        }
        return urls.map { url in
            ProjectFileEntry(name: url.lastPathComponent, inFolder: folderPath, isFolder: isFolder(url))
        }
    }

    /// A link to a folder lists as a folder, as `[ -d ]` sees it on an SSH host.
    private static func isFolder(_ url: URL) -> Bool {
        guard let values = try? url.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey]) else { return false }
        guard values.isSymbolicLink == true else { return values.isDirectory == true }
        return (try? url.resolvingSymlinksInPath().resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true
    }
}
