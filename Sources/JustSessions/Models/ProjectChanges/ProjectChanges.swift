import Foundation

struct ProjectChanges: Equatable, Sendable {
    enum Branch: Equatable, Sendable {
        case named(String)
        case detached(commit: String)
        case unborn(String)
    }

    static let shownChangeLimit = 1_000

    let repositoryPath: String
    let branch: Branch
    let ahead: Int?
    let behind: Int?
    let changes: [ProjectChange]
    let hasMoreChanges: Bool

    var addedLineCount: Int { changes.compactMap(\.lineCounts?.added).reduce(0, +) }
    var removedLineCount: Int { changes.compactMap(\.lineCounts?.removed).reduce(0, +) }
}
