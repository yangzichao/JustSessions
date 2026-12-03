import Foundation
import Testing

@testable import JustSessions

@MainActor
struct ProjectCLIStopsTests {
    private static let cutThreadID = "01a10846-4c77-75e2-bec8-ab638..."

    @Test func aTabsCLIFinishingItsTurnOrStoppingToAskNamesItsProjectEachTime() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let conversation = Conversation.fixture(provider: .codex, projectPath: "/srv/app", title: "Fix login", host: .ssh("devbox"))
        let store = ConversationStore(adapters: [], sessionNotifier: RecordingSessionNotifier())
        store.replaceConversations(on: .ssh("devbox"), with: [conversation])
        defer { store.closeAllTerminals() }
        let tab = TerminalSession(
            engine: .swiftTerm, conversation: conversation, provider: .codex, projectPath: conversation.projectPath, action: .resume,
            displayTitle: conversation.suggestedTitle,
            command: NativeCLICommand(
                executablePath: StandInCLI.executablePath, arguments: StandInCLI.arguments, workingDirectory: NSTemporaryDirectory(),
                environment: []),
            host: conversation.host)
        tab.startIfNeeded()
        store.openTerminal(tab)
        let registry = ClaudeLiveSessionRegistry(configurationDirectory: directory.appendingPathComponent("claude"))
        func sync(title: String) async {
            tab.updateTerminalTitle(title)
            await store.synchronizeCLIActivity(claudeRegistry: registry, liveSessionReporting: nil)
        }
        let projectKeys: Set = [conversation.projectDirectoryKey]

        await sync(title: "⠧ Working | \(Self.cutThreadID)")
        #expect(store.latestProjectCLIStops == nil)

        await sync(title: "Ready | \(Self.cutThreadID)")
        #expect(store.latestProjectCLIStops == ProjectCLIStops(sequenceNumber: 1, projectKeys: projectKeys))

        await sync(title: "Ready | \(Self.cutThreadID)")
        await sync(title: "⠋ Working | \(Self.cutThreadID)")
        #expect(store.latestProjectCLIStops?.sequenceNumber == 1)

        await sync(title: "[ ! ] Action Required | \(Self.cutThreadID)")
        #expect(store.latestProjectCLIStops == ProjectCLIStops(sequenceNumber: 2, projectKeys: projectKeys))
    }

    @Test func aSessionInTmuxWithNoTabNamesItsProjectAndAnUnknownSessionNamesNone() {
        let conversation = Conversation.fixture(provider: .claude, projectPath: "/srv/api", title: "Plan", host: .ssh("devbox"))
        let store = ConversationStore(adapters: [], sessionNotifier: RecordingSessionNotifier())
        store.replaceConversations(on: .ssh("devbox"), with: [conversation])

        store.noteProjectCLIStops(after: [
            SessionAttentionEvent(source: .detachedTmux(conversationID: "claude:missing"), reason: .finishedTurn)
        ])
        #expect(store.latestProjectCLIStops == nil)

        store.noteProjectCLIStops(after: [
            SessionAttentionEvent(source: .detachedTmux(conversationID: conversation.id), reason: .needsInput(reason: nil))
        ])
        #expect(store.latestProjectCLIStops == ProjectCLIStops(sequenceNumber: 1, projectKeys: [conversation.projectDirectoryKey]))
    }
}
