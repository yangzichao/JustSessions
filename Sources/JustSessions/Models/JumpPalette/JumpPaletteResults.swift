import Foundation

struct JumpPaletteResults: Equatable {
    struct Section: Equatable, Identifiable {
        enum Kind: Hashable {
            case waitingForYou
            case openTabs
            case recentSessions
            case matches
        }

        let kind: Kind
        let items: [JumpPaletteItem]
        var id: Kind { kind }
    }

    private static let mostShownBeforeTyping = 8
    private static let mostMatchesShown = 100

    let sections: [Section]
    var items: [JumpPaletteItem] { sections.flatMap(\.items) }

    init(of items: JumpPaletteItems, matching typedText: String) {
        let query = JumpPaletteQuery(typedText)
        sections =
            (query.isEmpty ? Self.sectionsBeforeTyping(items) : [Section(kind: .matches, items: Self.matches(of: query, in: items))])
            .filter { !$0.items.isEmpty }
    }

    private static func sectionsBeforeTyping(_ items: JumpPaletteItems) -> [Section] {
        [
            Section(kind: .waitingForYou, items: items.waitingForYou),
            Section(kind: .openTabs, items: Array(items.openTabs.prefix(mostShownBeforeTyping))),
            Section(kind: .recentSessions, items: Array(items.sessions.prefix(mostShownBeforeTyping))),
        ]
    }

    private static func matches(of query: JumpPaletteQuery, in items: JumpPaletteItems) -> [JumpPaletteItem] {
        let ranked = items.all.enumerated().compactMap { position, item in
            query.rank(of: item.searchableText).map { (rank: $0, position: position, item: item) }
        }
        return
            ranked
            .sorted { ($0.rank, $0.position) < ($1.rank, $1.position) }
            .prefix(mostMatchesShown)
            .map(\.item)
    }
}
