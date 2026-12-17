import Foundation
import Testing

@testable import JustSessions

struct CodexRolloutRunningTests {
    @Test func aCompressedSessionIsBetweenTurnsUntilCodexGoesOnWithIt() throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let tracker = CodexRolloutTurnTracker()
        let compressed = try home.compress(home.startThread([.user("Hello"), .event("task_started"), .event("task_complete")]))
        let listedFile = try #require(try home.listed(compressed)).sourceFile
        #expect(tracker.turnState(ofRolloutFile: listedFile) == .betweenTurns)

        let working = try home.goOn(with: compressed, [.event("task_started")])
        guard case .inTurn = tracker.turnState(ofRolloutFile: listedFile) else {
            Issue.record("The turn the plain file started isn't seen through the path listed before")
            return
        }

        _ = try home.goOn(with: working, [.event("task_complete")])
        #expect(tracker.turnState(ofRolloutFile: listedFile) == .betweenTurns)
    }

    @Test(arguments: CodexSessionShape.allCases)
    func theThreadInATerminalTitleIsFound(shape: CodexSessionShape) throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let rollout = try shape.save(in: home)
        let locator = CodexRolloutLocator(codexDirectory: home.codexDirectory)

        #expect(locator.sessionID(forThreadIDPrefix: String(rollout.threadID.prefix(28)), startedOnOrAfter: nil) == rollout.threadID)
    }

    @Test func aRevertedThreadsOpenFileNamesTheThread() throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let original = try home.startThread([.user("Hello"), .user("Left behind")])
        let reverted = try home.revert(original, to: 2, then: [])
        for rollout in [original, reverted] {
            #expect(OpenSessionFileName.sessionID(inOpenFilePath: rollout.file.path, provider: .codex) == original.threadID)
        }
        let compressed = try home.compress(reverted)
        #expect(OpenSessionFileName.sessionID(inOpenFilePath: compressed.file.path, provider: .codex) == nil)
    }
}
