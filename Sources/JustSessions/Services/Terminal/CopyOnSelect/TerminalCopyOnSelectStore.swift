import Combine
import Foundation

@MainActor
final class TerminalCopyOnSelectStore: ObservableObject {
    static let shared = TerminalCopyOnSelectStore()
    static let userDefaultsKey = "terminalCopiesOnSelect"
    static let defaultCopiesOnSelect = true

    @Published private(set) var copiesOnSelect: Bool
    private let userDefaults: UserDefaults

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        copiesOnSelect = userDefaults.object(forKey: Self.userDefaultsKey) as? Bool ?? Self.defaultCopiesOnSelect
    }

    func setCopiesOnSelect(_ copiesOnSelect: Bool) {
        guard copiesOnSelect != self.copiesOnSelect else { return }
        userDefaults.set(copiesOnSelect, forKey: Self.userDefaultsKey)
        self.copiesOnSelect = copiesOnSelect
    }
}
