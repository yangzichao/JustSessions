import AppKit

@testable import JustSessions

/// A choice and a pasteboard of the test's own, so that nothing it copies reaches the Mac's clipboard.
@MainActor
struct CopyOnSelectFixture {
    let store: TerminalCopyOnSelectStore
    let pasteboard = NSPasteboard.withUniqueName()
    private let settings: IsolatedUserDefaults

    init(copiesOnSelect: Bool) throws {
        settings = try IsolatedUserDefaults()
        store = TerminalCopyOnSelectStore(userDefaults: settings.userDefaults)
        store.setCopiesOnSelect(copiesOnSelect)
        pasteboard.clearContents()
        pasteboard.setString("copied before", forType: .string)
    }

    var copiedText: String? { pasteboard.string(forType: .string) }

    func use(in clipboard: TerminalSelectionClipboard) {
        clipboard.copyOnSelectStore = store
        clipboard.pasteboard = pasteboard
    }

    func tearDown() {
        pasteboard.releaseGlobally()
        settings.removeSuite()
    }
}
