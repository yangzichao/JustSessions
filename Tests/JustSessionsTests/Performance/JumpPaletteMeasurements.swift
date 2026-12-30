import Foundation
import Testing

@testable import JustSessions

@MainActor
@Suite(.serialized)
struct JumpPaletteMeasurements {
    nonisolated static var isEnabled: Bool {
        ProcessInfo.processInfo.environment["JUSTSESSIONS_PERF"] != nil
    }

    @Test(.enabled(if: isEnabled), arguments: [2_000, 10_000])
    func openingAndTyping(sessionCount: Int) throws {
        let isolatedUserDefaults = try IsolatedUserDefaults()
        defer { isolatedUserDefaults.removeSuite() }
        let store = ConversationStore(
            adapters: [], userDefaults: isolatedUserDefaults.userDefaults, windowRegistry: WorkspaceWindowRegistry(),
            startsBackgroundPolling: false)
        store.replaceConversations(
            on: .thisMac,
            with: (0..<sessionCount).map { index in
                Conversation.fixture(
                    sessionID: "\(index)-session",
                    projectPath: "/work/project-\(index % 200)",
                    title: "Session \(index): refactor the résumé parser and fix 登录 tests"
                )
            })
        _ = store.sidebarProjectGroups

        let clock = ContinuousClock()
        var items = JumpPaletteItems()
        let opening = clock.measure { items = store.jumpPaletteItems() }
        #expect(items.sessions.count == sessionCount)
        for typedText in ["r", "parser fix", "project-19 登录", "nothing here"] {
            var matchCount = 0
            let typing = clock.measure { matchCount = JumpPaletteResults(of: items, matching: typedText).items.count }
            print("jump palette, \(sessionCount) sessions, \"\(typedText)\": \(typing), \(matchCount) shown")
        }
        print("jump palette, \(sessionCount) sessions, opening: \(opening)")
    }
}
