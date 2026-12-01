import Foundation

struct ProjectChange: Identifiable, Hashable, Sendable {
    enum Kind: Hashable, Sendable {
        case modified
        case added
        case deleted
        case renamed(from: String)
        case copied(from: String)
        case typeChanged
        case untracked
        case conflicted
    }

    struct LineCounts: Hashable, Sendable {
        let added: Int
        let removed: Int
    }

    /// Relative to the repository's top folder, as Git writes it.
    let path: String
    let kind: Kind
    /// Nil for a binary file, and for an untracked one, which `git diff` doesn't count.
    var lineCounts: LineCounts?

    var id: String { path }

    var name: String { (path as NSString).lastPathComponent }

    var folder: String? {
        let folder = (path as NSString).deletingLastPathComponent
        return folder.isEmpty ? nil : folder
    }

    var originalPath: String? {
        switch kind {
        case .renamed(let originalPath), .copied(let originalPath): originalPath
        default: nil
        }
    }
}
