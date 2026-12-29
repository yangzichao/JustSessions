import SwiftUI

@MainActor
struct StatisticsRows {
    struct Row: Identifiable {
        let id: UsageSubject
        let title: Text
        var detail: String?
        var provider: ConversationProvider?
        var isTitledByProvider = false
        let amounts: UsageAmounts
    }

    private static let shownRowLimit = 200

    let rows: [Row]
    let hiddenRowCount: Int
    let removedSessions: UsageAmounts?
    let removedSessionCount: Int

    init(of breakdown: UsageBreakdown, in summary: UsageSummary, store: ConversationStore) {
        var rows: [Row] = []
        var removedSessions = UsageAmounts()
        var removedSessionCount = 0
        var listedCount = 0
        for row in summary.rows[breakdown] ?? [] {
            if case .session(let conversationID, _, _) = row.subject, store.conversation(withID: conversationID) == nil {
                removedSessions += row.amounts
                removedSessionCount += 1
                continue
            }
            listedCount += 1
            if listedCount <= Self.shownRowLimit { rows.append(Self.row(row, store: store)) }
        }
        self.rows = rows
        self.removedSessions = removedSessionCount > 0 ? removedSessions : nil
        self.removedSessionCount = removedSessionCount
        hiddenRowCount = listedCount - rows.count
    }

    private static func row(_ row: UsageBreakdownRow, store: ConversationStore) -> Row {
        switch row.subject {
        case .provider(let provider):
            Row(
                id: row.id, title: Text(verbatim: provider.rawValue), provider: provider, isTitledByProvider: true,
                amounts: row.amounts)
        case .model(let name):
            Row(
                id: row.id, title: name.isEmpty ? Text("Unknown model") : Text(verbatim: SessionModel(id: name)?.shortName ?? name),
                amounts: row.amounts)
        case .project(let project):
            Row(
                id: row.id, title: Text(verbatim: store.projectDisplayName(forProjectPath: project.key)),
                detail: project.copyablePath, amounts: row.amounts)
        case .unknownProject:
            Row(id: row.id, title: Text("No project"), amounts: row.amounts)
        case .session(let conversationID, let provider, let project):
            Row(
                id: row.id, title: Text(verbatim: store.conversation(withID: conversationID).map(store.title(for:)) ?? conversationID),
                detail: project.map { store.projectDisplayName(forProjectPath: $0.key) }, provider: provider, amounts: row.amounts)
        case .host(let host):
            Row(id: row.id, title: host == .thisMac ? Text("This Mac") : Text(verbatim: host.displayName), amounts: row.amounts)
        }
    }
}
