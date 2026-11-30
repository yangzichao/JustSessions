import Foundation

struct ProjectFileNameSearchResults: Equatable, Sendable {
    static let matchLimit = 200
    static let skippedFolderNames: Set<String> = [".git", "node_modules", ".build", "DerivedData", ".venv", "__pycache__"]

    let query: String
    let matches: [ProjectFileEntry]
    let hasMoreMatches: Bool

    init(query: String, foundMatches: [ProjectFileEntry]) {
        self.query = query
        matches = Array(foundMatches.sorted(by: Self.isListedBefore).prefix(Self.matchLimit))
        hasMoreMatches = foundMatches.count > Self.matchLimit
    }

    static func nameMatches(_ name: String, query: String) -> Bool {
        name.range(of: query, options: [.caseInsensitive, .diacriticInsensitive]) != nil
    }

    private static func isListedBefore(_ first: ProjectFileEntry, _ second: ProjectFileEntry) -> Bool {
        let firstDepth = folderDepth(of: first.path)
        let secondDepth = folderDepth(of: second.path)
        if firstDepth != secondDepth { return firstDepth < secondDepth }
        let order = first.path.localizedStandardCompare(second.path)
        return order == .orderedSame ? first.path < second.path : order == .orderedAscending
    }

    private static func folderDepth(of path: String) -> Int {
        path.utf8.reduce(0) { count, byte in byte == UInt8(ascii: "/") ? count + 1 : count }
    }
}
