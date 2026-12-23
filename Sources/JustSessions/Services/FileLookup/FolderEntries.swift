import Darwin
import Foundation

/// What a folder holds, without hidden entries, as `readdir` lists it: names with their types. FileManager also makes a
/// URL of every entry and reads its attributes, before the caller can turn the entry down by its name.
struct FolderEntries {
    struct Entry {
        let name: String
        let isRegularFile: Bool
        let isFolder: Bool
    }

    let entries: [Entry]
    private let resolvedPath: String

    /// Like FileManager, this lists nothing for a symbolic link to a folder, and resolves the links before it.
    init?(of folder: URL) {
        guard FileStatus(of: folder)?.isFolder == true, let resolvedPath = Self.resolvingLinks(in: folder.path) else { return nil }
        self.init(resolvedPath: resolvedPath)
    }

    private init?(resolvedPath: String) {
        guard let stream = opendir(resolvedPath) else { return nil }
        defer { closedir(stream) }
        var entries: [Entry] = []
        while let entry = readdir(stream) {
            let name = withUnsafePointer(to: &entry.pointee.d_name) {
                $0.withMemoryRebound(to: CChar.self, capacity: Int(entry.pointee.d_namlen) + 1) { String(cString: $0) }
            }
            guard !name.hasPrefix(".") else { continue }
            switch Int32(entry.pointee.d_type) {
            case DT_UNKNOWN:
                let status = FileStatus(path: resolvedPath + "/" + name)
                entries.append(Entry(name: name, isRegularFile: status?.isRegularFile == true, isFolder: status?.isFolder == true))
            case let type:
                entries.append(Entry(name: name, isRegularFile: type == DT_REG, isFolder: type == DT_DIR))
            }
        }
        self.entries = entries
        self.resolvedPath = resolvedPath
    }

    func url(of entry: Entry) -> URL {
        URL(fileURLWithPath: resolvedPath + "/" + entry.name, isDirectory: entry.isFolder)
    }

    /// The regular files in this folder and all folders inside it whose names are wanted.
    func regularFilesAtAnyDepth(named isWanted: (String) throws -> Bool) rethrows -> [URL] {
        var files: [URL] = []
        for entry in entries {
            if entry.isFolder {
                files += try FolderEntries(resolvedPath: resolvedPath + "/" + entry.name)?.regularFilesAtAnyDepth(named: isWanted) ?? []
            } else if try isWanted(entry.name), entry.isRegularFile {
                files.append(url(of: entry))
            }
        }
        return files
    }

    private static func resolvingLinks(in path: String) -> String? {
        guard let resolved = realpath(path, nil) else { return nil }
        defer { free(resolved) }
        return String(cString: resolved)
    }
}
