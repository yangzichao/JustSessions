import Foundation

struct ProjectFileNameSearchResults: Equatable, Sendable {
    static let matchLimit = 200
    static let skippedFolderNames: Set<String> = [".git", "node_modules"]

    let query: String
    let matches: [ProjectFileEntry]
    let hasMoreMatches: Bool

    init(query: String, foundMatches: [ProjectFileEntry]) {
        self.query = query
        let sortedMatches = foundMatches.sorted { first, second in
            let order = first.path.localizedStandardCompare(second.path)
            return order == .orderedSame ? first.path < second.path : order == .orderedAscending
        }
        matches = Array(sortedMatches.prefix(Self.matchLimit))
        hasMoreMatches = foundMatches.count > Self.matchLimit
    }

    static func nameMatches(_ name: String, query: String) -> Bool {
        name.range(of: query, options: [.caseInsensitive, .diacriticInsensitive]) != nil
    }
}
