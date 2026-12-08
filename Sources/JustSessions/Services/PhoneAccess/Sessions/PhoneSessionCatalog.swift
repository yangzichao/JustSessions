import Foundation
import JustSessionsPhoneProtocol

struct PhoneRunningSession: Equatable, Sendable {
    let summary: PhoneSessionSummary
    let conversation: Conversation?

    var tmuxSessionName: String { summary.id }
}

@MainActor
enum PhoneSessionCatalog {
    static func runningSessions(in stores: [ConversationStore], now: Date = .now) -> [PhoneRunningSession] {
        var sessions: [PhoneRunningSession] = []
        var listedNames: Set<String> = []
        for store in stores {
            for tab in store.terminalSessions where tab.host == .thisMac && tab.isRunning {
                guard let provider = tab.provider, let name = tab.tmuxSessionName, listedNames.insert(name).inserted else { continue }
                sessions.append(
                    PhoneRunningSession(
                        summary: summary(
                            id: name,
                            provider: provider,
                            title: tab.displayTitle,
                            projectName: store.projectDisplayName(forProjectPath: tab.projectDirectoryKey),
                            activity: tab.cliActivity,
                            waitingSince: store.waitingForYouStartTimes.startTime(of: tab.attentionSource) ?? now
                        ),
                        conversation: tab.conversation
                    ))
            }
        }
        guard let store = stores.first else { return sorted(sessions) }
        for name in (store.tmuxSessionNamesByHost[.thisMac] ?? []).sorted() where !listedNames.contains(name) {
            guard let session = TmuxSessionName.session(named: name),
                let conversation = store.conversation(
                    withID: Conversation.id(provider: session.provider, sessionID: session.sessionID, host: .thisMac)),
                !store.hiddenConversationProviders.hides(conversation.provider)
            else { continue }
            let source = SessionAttentionSource.detachedTmux(conversationID: conversation.id)
            sessions.append(
                PhoneRunningSession(
                    summary: summary(
                        id: name,
                        provider: conversation.provider,
                        title: store.title(for: conversation),
                        projectName: store.projectDisplayName(forProjectPath: conversation.projectDirectoryKey),
                        activity: store.detachedCLIActivities[conversation.id],
                        waitingSince: store.waitingForYouStartTimes.startTime(of: source) ?? now
                    ),
                    conversation: conversation
                ))
        }
        return sorted(sessions)
    }

    static func summary(
        id: String, provider: ConversationProvider, title: String, projectName: String, activity: CLIActivity?, waitingSince: Date
    ) -> PhoneSessionSummary {
        let status: PhoneSessionStatus
        var wait: PhoneSessionWait?
        switch activity {
        case .working:
            status = .working
        case .needsInput(let reason):
            status = .waiting
            wait = PhoneSessionWait(reason: reason ?? AppLocalization.string("Waiting for your answer"), since: waitingSince)
        case .idle, nil:
            status = .idle
        }
        return PhoneSessionSummary(id: id, toolName: provider.rawValue, title: title, projectName: projectName, status: status, wait: wait)
    }

    private static func sorted(_ sessions: [PhoneRunningSession]) -> [PhoneRunningSession] {
        sessions.sorted { first, second in
            let firstRank = rank(first.summary.status)
            let secondRank = rank(second.summary.status)
            if firstRank != secondRank { return firstRank < secondRank }
            if let firstWait = first.summary.wait?.since, let secondWait = second.summary.wait?.since, firstWait != secondWait {
                return firstWait < secondWait
            }
            return first.summary.title.localizedStandardCompare(second.summary.title) == .orderedAscending
        }
    }

    private static func rank(_ status: PhoneSessionStatus) -> Int {
        switch status {
        case .waiting: 0
        case .working: 1
        case .idle: 2
        }
    }
}
