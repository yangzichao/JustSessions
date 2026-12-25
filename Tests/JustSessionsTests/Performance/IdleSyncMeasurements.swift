import Foundation
import Testing

@testable import JustSessions

@MainActor
@Suite(.serialized)
struct IdleSyncMeasurements {
    private static let runningTabCount = 24
    private static let waitingTabCount = 9
    private static let listedSessionCount = 3_000
    private static let roundCount = 60

    @Test func theSyncsOfEachSecondWhileNothingChanges() async throws {
        guard ProcessInfo.processInfo.environment["JUSTSESSIONS_PERF"] != nil else { return }
        let sandbox = try TabReopeningSandbox()
        defer { sandbox.tearDown() }
        try writeExecutableScript(
            "#!/bin/sh\n[ \"$1\" = -V ] && echo 'tmux 3.6a'\nexit 0\n", to: sandbox.binaryDirectory.appendingPathComponent("tmux"))
        let store = sandbox.makeStore()
        defer { store.closeAllTerminals() }
        try #require(store.commandResolver.refreshThisMacTmuxServer() != nil)
        let sessions = sandbox.root.appendingPathComponent("sessions")
        try FileManager.default.createDirectory(at: sessions, withIntermediateDirectories: true)
        let conversations = try Self.conversations(in: sandbox)
        store.replaceConversations(on: .thisMac, with: conversations)
        for index in 0..<Self.runningTabCount + Self.waitingTabCount {
            let isWaiting = index >= Self.runningTabCount
            let tab = Self.makeTab(for: conversations[index * 10], startsOnceShown: isWaiting)
            store.insertReopenedTerminal(tab, at: index, selecting: false)
            guard !isWaiting else { continue }
            let processID = Int32(900_000 + index)
            tab.tmuxPaneProcessID = processID
            try Self.registryRecord(processID: processID, sessionID: try #require(tab.conversation).sessionID)
                .write(to: sessions.appendingPathComponent("\(processID).json"))
        }
        let registry = ClaudeLiveSessionRegistry(configurationDirectory: sandbox.root)
        let readers = AppendedSessionNameReaders()

        try await measure("live names") { store.synchronizeClaudeLiveNames(registry: registry) }
        try await measure("activity") { await store.synchronizeCLIActivity(claudeRegistry: registry, liveSessionReporting: nil) }
        try await measure("appended names") { await store.followAppendedSessionNames(readers: readers, codexDirectory: sandbox.root) }
        try await measure("tmux processes, without tmux itself") { await store.lookUpTmuxPaneProcesses() }
    }

    private func measure(_ name: String, _ sync: () async -> Void) async throws {
        for _ in 0..<5 { await sync() }
        var millionInstructions: [Double] = []
        var wallTimes: [Duration] = []
        let clock = ContinuousClock()
        for _ in 0..<Self.roundCount {
            let instructionsAtStart = ProcessInstructions.count()
            let start = clock.now
            await sync()
            wallTimes.append(clock.now - start)
            millionInstructions.append(Double(ProcessInstructions.count() - instructionsAtStart) / 1e6)
            try await Task.sleep(for: .milliseconds(5))
        }
        let scenario = "IdleSync, \(Self.runningTabCount) running and \(Self.waitingTabCount) waiting tabs, \(name)"
        perfReport(scenario, "median", String(format: "%.2f million instructions", millionInstructions.sorted()[Self.roundCount / 2]))
        perfReport(scenario, "median wall clock", wallTimes.sorted()[Self.roundCount / 2])
    }

    private static func conversations(in sandbox: TabReopeningSandbox) throws -> [Conversation] {
        let now = Date.now
        return try (0..<listedSessionCount).map { index in
            let transcript = sandbox.root.appendingPathComponent("transcript-\(index).jsonl")
            if index < (runningTabCount + waitingTabCount) * 10 {
                try Data("{}\n".utf8).write(to: transcript)
            }
            return .fixture(
                provider: .claude, projectPath: sandbox.project.path, title: "Session \(index)",
                updatedAt: now.addingTimeInterval(-Double(index) * 60), sourceFile: transcript)
        }
    }

    private static func makeTab(for conversation: Conversation, startsOnceShown: Bool) -> TerminalSession {
        TerminalSession(
            engine: .swiftTerm,
            conversation: conversation,
            provider: .claude,
            projectPath: conversation.projectPath,
            action: .resume,
            displayTitle: conversation.suggestedTitle,
            command: NativeCLICommand(
                executablePath: "/usr/bin/true", arguments: [], workingDirectory: conversation.projectPath, environment: []),
            tmuxSessionName: TmuxSessionName.forConversation(conversation),
            startsOnceShown: startsOnceShown
        )
    }

    private static func registryRecord(processID: Int32, sessionID: String) -> Data {
        Data(
            """
            {"pid":\(processID),"sessionId":"\(sessionID)","cwd":"/Users/example/project","startedAt":1790264417562,\
            "version":"2.1.300","kind":"interactive","entrypoint":"cli","name":"fix-terminal-color-environment",\
            "nameSource":"user","nameSince":1790264423665,"status":"idle","updatedAt":1790264450064}
            """.utf8)
    }
}
