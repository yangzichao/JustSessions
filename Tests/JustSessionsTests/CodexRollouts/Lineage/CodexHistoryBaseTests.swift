import Foundation
import Testing

@testable import JustSessions

struct CodexHistoryBaseTests {
    private static let parentID = "01a10846-4c77-75e2-bec8-ab638c1d2e3f"
    private static let ownID = "01a10999-4c77-75e2-bec8-ab638c1d2e3f"
    private static let revertedRolloutID = "01a10aaa-4c77-75e2-bec8-ab638c1d2e3f"

    private static func meta(baseID: String = parentID, baseEnd: Int = 10, _ fields: [String: Any] = [:]) -> [String: Any] {
        let base: [String: Any] = ["thread_id": baseID, "end_ordinal_exclusive": baseEnd, "end_byte_offset": 4_096]
        return ["id": ownID, "history_base": base].merging(fields) { $1 }
    }

    @Test func aForkNamesTheRolloutAndWhereItsPartEnds() throws {
        let base = try #require(CodexHistoryBase(sessionMeta: Self.meta(["forked_from_id": Self.parentID]), ownRolloutID: Self.ownID))
        #expect(base.rolloutID == Self.parentID)
        #expect(base.endByteOffset == 4_096)
    }

    @Test func missingOrUnusableFieldsAreNoBase() {
        let unusable: [[String: Any]] = [
            ["id": Self.ownID], ["history_base": "text"], ["history_base": ["thread_id": Self.parentID]],
            ["history_base": ["thread_id": "../../etc/passwd", "end_byte_offset": 10]],
            ["history_base": ["thread_id": Self.parentID, "end_byte_offset": 0]],
            ["history_base": ["thread_id": Self.parentID, "end_byte_offset": "10"]],
        ]
        for meta in unusable { #expect(CodexHistoryBase(sessionMeta: meta, ownRolloutID: Self.ownID) == nil) }
    }

    /// Codex doesn't show what an attached thread was given from its parent.
    @Test(arguments: [
        (baseEnd: 10, forkedFromEnd: 10, isShown: false),
        (baseEnd: 8, forkedFromEnd: 10, isShown: false),
        (baseEnd: 15, forkedFromEnd: 10, isShown: true),
    ])
    func anAttachedThreadStartsAtItself(baseEnd: Int, forkedFromEnd: Int, isShown: Bool) {
        let attached: [String: Any] = [
            "attached_thread": true, "forked_from_id": Self.parentID, "forked_from_ordinal_exclusive": forkedFromEnd,
        ]
        let base = CodexHistoryBase(sessionMeta: Self.meta(baseEnd: baseEnd, attached), ownRolloutID: Self.ownID)
        #expect((base != nil) == isShown)
    }

    @Test func anAttachedThreadWithoutItsForkPointGoesByTheRolloutItContinues() {
        let attached: [String: Any] = ["attached_thread": true, "forked_from_id": Self.parentID]
        #expect(CodexHistoryBase(sessionMeta: Self.meta(attached), ownRolloutID: Self.ownID) == nil)
        #expect(CodexHistoryBase(sessionMeta: Self.meta(attached), ownRolloutID: Self.revertedRolloutID) == nil)
        #expect(CodexHistoryBase(sessionMeta: Self.meta(baseID: Self.ownID, attached), ownRolloutID: Self.revertedRolloutID) != nil)
    }
}
