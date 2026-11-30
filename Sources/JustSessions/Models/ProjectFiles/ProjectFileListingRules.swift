import Foundation

enum ProjectFileListingRules {
    static let hiddenNames: Set<String> = [".git", ".DS_Store"]

    static func listed(_ entries: [ProjectFileEntry]) -> [ProjectFileEntry] {
        entries.filter { !hiddenNames.contains($0.name) }.sorted(by: isListedBefore)
    }

    static func isListedBefore(_ first: ProjectFileEntry, _ second: ProjectFileEntry) -> Bool {
        if first.isFolder != second.isFolder { return first.isFolder }
        let order = first.name.localizedStandardCompare(second.name)
        return order == .orderedSame ? first.name < second.name : order == .orderedAscending
    }
}
