import Foundation

struct ProjectFileReference: Hashable, Sendable {
    let host: SessionHost
    let path: String
    let projectPath: String

    var name: String { (path as NSString).lastPathComponent }

    var relativePath: String { ProjectFilePath.relative(path, toProject: projectPath) }

    var relativeFolder: String? {
        let folder = ProjectFilePath.parent(of: relativePath)
        return folder == "/" ? nil : folder
    }

    /// `host:/path` on an SSH host, the form `scp` and `rsync` accept; the plain path on this Mac.
    var copyablePath: String { ProjectLocation(host: host, path: path).copyablePath }

    var fileURLOnThisMac: URL? {
        host == .thisMac ? URL(fileURLWithPath: path) : nil
    }
}
