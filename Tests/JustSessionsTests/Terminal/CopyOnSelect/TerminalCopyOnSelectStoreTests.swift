import Testing

@testable import JustSessions

@MainActor
struct TerminalCopyOnSelectStoreTests {
    @Test func selectingCopiesUntilTurnedOff() throws {
        let settings = try IsolatedUserDefaults()
        defer { settings.removeSuite() }

        #expect(TerminalCopyOnSelectStore(userDefaults: settings.userDefaults).copiesOnSelect)
    }

    @Test(arguments: [false, true])
    func theChoiceIsKeptForTheNextLaunch(_ copiesOnSelect: Bool) throws {
        let settings = try IsolatedUserDefaults()
        defer { settings.removeSuite() }
        let store = TerminalCopyOnSelectStore(userDefaults: settings.userDefaults)
        store.setCopiesOnSelect(!copiesOnSelect)

        store.setCopiesOnSelect(copiesOnSelect)

        #expect(store.copiesOnSelect == copiesOnSelect)
        #expect(TerminalCopyOnSelectStore(userDefaults: settings.userDefaults).copiesOnSelect == copiesOnSelect)
    }
}
