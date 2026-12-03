import Foundation

struct UsedProjects: Equatable {
    static let userDefaultsKey = "usedProjectPaths"

    private(set) var projectPaths: Set<String>

    init(projectPaths: Set<String> = []) {
        self.projectPaths = projectPaths
    }

    static func load(from userDefaults: UserDefaults) -> UsedProjects {
        guard let savedPaths = userDefaults.stringArray(forKey: userDefaultsKey) else {
            let seeded = seededFromTabsOpenAtLastQuit(in: userDefaults)
            seeded.save(to: userDefaults)
            return seeded
        }
        return UsedProjects(projectPaths: Set(savedPaths))
    }

    func save(to userDefaults: UserDefaults) {
        userDefaults.set(projectPaths.sorted(), forKey: Self.userDefaultsKey)
    }

    func contains(_ projectPath: String) -> Bool {
        projectPaths.contains(projectPath)
    }

    mutating func markUsed(_ usedPaths: Set<String>) {
        projectPaths.formUnion(usedPaths)
    }

    mutating func forget(_ forgottenPaths: Set<String>) {
        projectPaths.subtract(forgottenPaths)
    }

    private static func seededFromTabsOpenAtLastQuit(in userDefaults: UserDefaults) -> UsedProjects {
        UsedProjects(projectPaths: Set(TerminalTabsToReopen.load(from: userDefaults).tabs.map(\.projectDirectoryKey)))
    }
}
