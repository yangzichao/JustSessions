import Foundation
import Testing

@testable import JustSessions

@MainActor
struct StatisticsRowsTests {
    private let settings: IsolatedUserDefaults
    private let store: ConversationStore

    init() throws {
        settings = try IsolatedUserDefaults()
        store = ConversationStore(adapters: [], userDefaults: settings.userDefaults, startsBackgroundPolling: false)
    }

    @Test func sessionsNoLongerListedShareOneRow() {
        defer { settings.removeSuite() }
        let listed = Conversation.fixture(sessionID: "listed")
        store.replaceConversations(on: .thisMac, with: [listed])

        let rows = StatisticsRows(of: .session, in: summary(sessionIDs: ["gone", listed.id, "gone too"]), store: store)

        #expect(rows.rows.map(\.id) == [subject(listed.id)])
        #expect(rows.removedSessionCount == 2)
        #expect(rows.removedSessions?.costInUSD == 2)
        #expect(rows.hiddenRowCount == 0)
    }

    @Test func aLongListEndsAfterTheMostExpensiveOnes() {
        defer { settings.removeSuite() }
        let listed = (0..<230).map { Conversation.fixture(sessionID: "\($0)") }
        store.replaceConversations(on: .thisMac, with: listed)

        let rows = StatisticsRows(of: .session, in: summary(sessionIDs: listed.map(\.id)), store: store)

        #expect(rows.rows.map(\.id) == listed.prefix(200).map { subject($0.id) })
        #expect(rows.hiddenRowCount == 30)
        #expect(rows.removedSessions == nil)
    }

    private func subject(_ conversationID: String) -> UsageSubject {
        .session(conversationID: conversationID, provider: .claude, project: nil)
    }

    private func summary(sessionIDs: [String]) -> UsageSummary {
        let rows = sessionIDs.map { UsageBreakdownRow(subject: subject($0), amounts: UsageAmounts(costInUSD: 1)) }
        return UsageSummary(firstDay: UsageDay(number: 0), lastDay: UsageDay(number: 0), rows: [.session: rows])
    }
}
