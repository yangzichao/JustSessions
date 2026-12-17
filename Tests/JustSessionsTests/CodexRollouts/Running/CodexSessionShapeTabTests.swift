import Foundation
import Testing

@testable import JustSessions

@MainActor
struct CodexSessionShapeTabTests {
    private static let nextTurn: [CodexThreadLine] = [
        .event("task_started"), .user("Now the parser itself"), .assistant("The parser is written."), .event("task_complete"),
    ]

    @Test(arguments: [CodexSessionShape.compressed, .compressedForkOfCompressed, .compressedReverted])
    func aCompressedSessionGoesOnInItsTab(shape: CodexSessionShape) async throws {
        guard let app = try UnseenTurnSandboxApp.make() else { return }
        defer { app.tearDown() }
        try app.sandbox.writeExecutable(named: "codex", script: StandInCodexTab.script)
        let home = try CodexThreadHome(root: app.sandbox.root, projectPath: app.sandbox.project.path)
        let rollout = try shape.save(in: home)
        try StandInCodexTab.keepPlainCopy(of: rollout, in: home)
        try StandInCodexTab.setNextTurn(Self.nextTurn, startingAt: rollout.firstOrdinal + rollout.lines.count, in: home)
        try await Self.refresh(app)
        let sessionCount = app.store.conversations.count
        let listed = try #require(app.store.conversations.first { $0.sessionID == rollout.threadID })
        #expect(CodexRolloutFile.isCompressed(listed.sourceFile))

        app.store.launch(listed, action: .resume)
        let tab = try #require(app.store.terminalSessions.first)
        tab.startIfNeeded()
        try #require(await app.sandbox.waitForPaneProcess(in: app.store, for: tab), "\(app.sandbox.launchDiagnostics(for: tab))")
        let plainFile = CodexRolloutFile.plainForm(of: rollout.file)
        try #require(await app.sandbox.waitUntil { FileManager.default.fileExists(atPath: plainFile.path) })
        try #require(tab.terminalView as? SelectableTerminalView).send(txt: "Now the parser itself\r")
        let nextTurn: [TranscriptEntry.Content] = [.userMessage("Now the parser itself"), .assistantMessage("The parser is written.")]
        try #require(
            await app.sandbox.waitUntil { (try? Data(contentsOf: plainFile))?.range(of: Data("The parser is written.".utf8)) != nil })

        // The preview opened before the tab still has the path of the compressed file.
        let page = try await TranscriptPageSource(file: listed.sourceFile, provider: .codex).read(.latest)
        #expect(page.entries.map(\.content) == CodexSessionShape.contents + nextTurn)
        try await Self.refresh(app)
        let goneOn = try #require(app.store.conversations.first { $0.sessionID == rollout.threadID })
        #expect(goneOn.sourceFile.lastPathComponent == plainFile.lastPathComponent)
        #expect(goneOn.id == listed.id)
        #expect(app.store.title(for: goneOn) == shape.title)
        #expect(app.store.conversations.count == sessionCount)
        #expect(app.store.hasTerminal(for: goneOn))
        #expect(app.store.terminalSessions.count == 1)
    }

    @Test(arguments: [CodexSessionShape.compressed, .compressedForkOfCompressed, .compressedReverted])
    func aBranchOfACompressedSessionLinksToItsFork(shape: CodexSessionShape) async throws {
        guard let app = try UnseenTurnSandboxApp.make() else { return }
        defer { app.tearDown() }
        try app.sandbox.writeExecutable(named: "codex", script: StandInCodexTab.script)
        let home = try CodexThreadHome(root: app.sandbox.root, projectPath: app.sandbox.project.path)
        let parent = try shape.save(in: home)
        let fork = try home.fork(
            parent, after: parent.lines.count, then: [.user("Try it with a table"), .assistant("The table is drawn.")])
        try StandInCodexTab.holdBackUntilForking(fork, in: home)
        try await Self.refresh(app)
        let listed = try #require(app.store.conversations.first { $0.sessionID == parent.threadID })

        app.store.launch(listed, action: .branch)
        let tab = try #require(app.store.terminalSessions.first)
        tab.startIfNeeded()
        try #require(await app.sandbox.waitForPaneProcess(in: app.store, for: tab), "\(app.sandbox.launchDiagnostics(for: tab))")
        var hasLinked = false
        for _ in 0..<600 where !hasLinked {
            await app.store.discoverNewSessions(mayRefresh: true)
            hasLinked = tab.conversation != nil
            if !hasLinked { try await Task.sleep(for: .milliseconds(50)) }
        }

        let branch = try #require(tab.conversation)
        #expect(branch.sessionID == fork.threadID)
        #expect(app.store.title(for: branch) == "Try it with a table")
        #expect(!app.store.hasTerminal(for: listed))
        #expect(FileManager.default.fileExists(atPath: parent.file.path))
        let page = try await TranscriptPageSource(file: branch.sourceFile, provider: .codex).read(.latest)
        #expect(
            page.entries.map(\.content) == CodexSessionShape.contents + [
                .userMessage("Try it with a table"), .assistantMessage("The table is drawn."),
            ])
    }

    private static func refresh(_ app: UnseenTurnSandboxApp) async throws {
        app.store.refreshThisMac()
        try #require(await app.sandbox.waitUntil { !app.store.isScanningThisMac && !app.store.conversations.isEmpty })
    }
}
