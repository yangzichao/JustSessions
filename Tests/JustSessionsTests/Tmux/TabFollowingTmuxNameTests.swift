import Foundation
import Testing

@testable import JustSessions

@MainActor
struct TabFollowingTmuxNameTests {
    @Test func theSessionATabLeftNoLongerShowsAsRunningInTmuxWithoutATab() {
        let store = ConversationStore(adapters: [], startsBackgroundPolling: false)
        let host = SessionHost.ssh("devbox")
        let sessionLeft = Conversation.fixture(provider: .opencode, sessionID: "ses_left", host: host)
        let sessionFollowed = Conversation.fixture(provider: .opencode, sessionID: "ses_followed", host: host)
        let otherTmuxSession = TmuxSessionName.forConversation(
            Conversation.fixture(provider: .opencode, sessionID: "ses_other", host: host))
        let tab = TerminalSession(
            engine: .swiftTerm,
            conversation: sessionFollowed,
            provider: .opencode,
            projectPath: sessionFollowed.projectPath,
            action: .resume,
            displayTitle: "Session",
            command: NativeCLICommand(executablePath: "/usr/bin/true", arguments: [], workingDirectory: "/tmp", environment: []),
            host: host,
            tmuxSessionName: TmuxSessionName.forConversation(sessionLeft)
        )
        store.tmuxSessionNamesByHost[host] = [TmuxSessionName.forConversation(sessionLeft), otherTmuxSession]

        store.adoptSessionTmuxName(for: tab, remoteRunner: RemoteHostCommandRunner { _, _, _ in (0, "") })

        #expect(!store.isRunningInTmux(sessionLeft))
        #expect(store.isRunningInTmux(sessionFollowed))
        #expect(store.tmuxSessionNamesByHost[host]?.contains(otherTmuxSession) == true)
    }
}
