import Foundation
import Testing

@testable import JustSessions

struct CodexRolloutFileNameTests {
    private static let threadID = "01a10846-4c77-75e2-bec8-ab638c1d2e3f"
    private static let rolloutID = "01a10999-4c77-75e2-bec8-ab638c1d2e3f"

    @Test(arguments: [".jsonl", ".jsonl.zst"])
    func aNameHoldsTheThreadAndTheRolloutARevertMade(suffix: String) throws {
        let original = try #require(CodexRolloutFileName("rollout-2026-12-01T10-00-00-\(Self.threadID)\(suffix)"))
        #expect(original.threadID == Self.threadID && original.rolloutID == Self.threadID && !original.isOfRevertedThread)

        let reverted = try #require(CodexRolloutFileName("rollout-2026-12-01T10-00-00-\(Self.threadID)_\(Self.rolloutID)\(suffix)"))
        #expect(reverted.threadID == Self.threadID && reverted.rolloutID == Self.rolloutID && reverted.isOfRevertedThread)
    }

    @Test(arguments: [
        "rollout-2026-12-01T10-00-00-\(threadID).json", "rollout-2026-12-01T10-00-00-\(threadID).jsonl.tmp",
        "rollout-2026-12-01T10-00-00-\(threadID).jsonl.gz", "session-\(threadID).jsonl", "rollout-notes.jsonl",
        "rollout-2026-12-01T10-00-00-notes_\(rolloutID).jsonl",
    ])
    func otherNamesAreNotRollouts(name: String) {
        #expect(CodexRolloutFileName(name) == nil)
    }

    @Test func thePlainFormIsTheCurrentOneWhileBothExist() throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let plain = try home.startThread([.user("Hello")]).file
        let compressed = CodexRolloutFile.compressedForm(of: plain)
        #expect([plain, compressed].map(CodexRolloutFile.current) == [plain, plain])

        try Data().write(to: compressed)
        #expect([plain, compressed].map(CodexRolloutFile.current) == [plain, plain])

        try FileManager.default.removeItem(at: plain)
        #expect([plain, compressed].map(CodexRolloutFile.current) == [compressed, compressed])

        try FileManager.default.removeItem(at: compressed)
        #expect([plain, compressed].map(CodexRolloutFile.current) == [plain, compressed])
        #expect(!CodexRolloutFile.existsInEitherForm(plain))
    }
}
