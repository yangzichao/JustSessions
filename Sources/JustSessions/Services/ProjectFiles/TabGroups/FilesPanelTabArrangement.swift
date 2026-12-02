import Foundation

struct FilesPanelTabArrangement: Equatable {
    enum FixedTab: String, Codable {
        case files
        case changes

        var item: FilesPanelTabItem {
            switch self {
            case .files: .files
            case .changes: .changes
            }
        }

        init?(_ item: FilesPanelTabItem) {
            switch item {
            case .files: self = .files
            case .changes: self = .changes
            case .file: return nil
            }
        }
    }

    struct Group: Equatable, Codable {
        var tabs: [FixedTab]
        var selectedTab: FixedTab?
    }

    var groups: [Group]

    static let standard = FilesPanelTabArrangement(groups: [Group(tabs: [.files, .changes], selectedTab: .files)])

    var isValid: Bool {
        let tabs = groups.flatMap(\.tabs)
        return (1...FilesPanelTabGroups.maximumGroupCount).contains(groups.count)
            && tabs.count == 2 && Set(tabs) == [.files, .changes]
            && groups.allSatisfy { group in !group.tabs.isEmpty && group.selectedTab.map(group.tabs.contains) != false }
    }
}

extension FilesPanelTabArrangement: RawRepresentable {
    private struct Stored: Codable {
        let groups: [Group]
    }

    init?(rawValue: String) {
        guard let stored = try? JSONDecoder().decode(Stored.self, from: Data(rawValue.utf8)) else { return nil }
        let decoded = FilesPanelTabArrangement(groups: stored.groups)
        guard decoded.isValid else { return nil }
        self = decoded
    }

    var rawValue: String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        guard let data = try? encoder.encode(Stored(groups: groups)) else { return "" }
        return String(decoding: data, as: UTF8.self)
    }
}
