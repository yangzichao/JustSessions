import Foundation
import Testing

@testable import JustSessions

@MainActor
struct CodexSessionShapeDeletionTests {
    @Test(arguments: CodexSessionShape.allCases)
    func deletingASessionRemovesEveryFileOfItsThreadAndNoOther(shape: CodexSessionShape) async throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let sandbox = try DeletionSandbox()
        defer { sandbox.remove() }
        let rollout = try shape.save(in: home)
        let unrelated = try home.compress(home.startThread([.user("Unrelated")]))
        let others = Self.rolloutFiles(in: home).filter { !$0.contains(rollout.threadID) }
        let codex = try StandInCodexDelete.install(in: home)
        let sessions = try home.adapter.discover()
        let store = sandbox.makeStore(
            listing: sessions, adapters: [CodexAdapter(codexDirectory: home.codexDirectory, deletionExecutableURL: codex)])

        store.delete(try #require(sessions.first { $0.sessionID == rollout.threadID }))
        try await expectEventually { !store.isDeletingSessions }

        #expect(store.errorMessage == nil)
        #expect(Self.rolloutFiles(in: home) == others)
        #expect(others.contains(unrelated.file.lastPathComponent))
        #expect(!store.conversations.contains { $0.sessionID == rollout.threadID })
        #expect(store.conversations.count == sessions.count - 1)
    }

    @Test(arguments: [false, true])
    func deletingAParentWithItsForksDeletesTheForksFirst(isCompressed: Bool) async throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let sandbox = try DeletionSandbox()
        defer { sandbox.remove() }
        var parent = try home.startThread([.user("Parent")])
        var fork = try home.fork(parent, after: 2, then: [.user("Fork")])
        var forkOfFork = try home.fork(fork, after: 2, then: [.user("Fork of the fork")])
        if isCompressed { (parent, fork, forkOfFork) = (try home.compress(parent), try home.compress(fork), try home.compress(forkOfFork)) }
        let codex = try StandInCodexDelete.install(in: home, forks: [(fork, parent), (forkOfFork, fork)])
        let sessions = try home.adapter.discover().sorted { $0.sessionID < $1.sessionID }
        let store = sandbox.makeStore(
            listing: sessions, adapters: [CodexAdapter(codexDirectory: home.codexDirectory, deletionExecutableURL: codex)])

        store.deleteConversations(sessions)
        try await expectEventually { !store.isDeletingSessions }

        #expect(store.errorMessage == nil)
        #expect(store.conversations.isEmpty)
        #expect(Self.rolloutFiles(in: home).isEmpty)
        #expect(StandInCodexDelete.threadsAskedToDelete(in: home) == [forkOfFork, fork, parent].map(\.threadID))
    }

    enum WhatKeepsIt: CaseIterable {
        case fork, archivedFork, sideChat
    }

    @Test(arguments: WhatKeepsIt.allCases)
    func aParentCodexWontDeleteStaysListedWithTheReason(whatKeepsIt: WhatKeepsIt) async throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let sandbox = try DeletionSandbox()
        defer { sandbox.remove() }
        let parent = try home.compress(home.startThread([.user("Parent")]))
        let fork =
            switch whatKeepsIt {
            case .fork: try home.fork(parent, after: 2, then: [.user("Fork")])
            case .archivedFork: try home.archive(home.fork(parent, after: 2, then: [.user("Fork")]))
            case .sideChat: try home.fork(parent, after: 2, then: [.user("Aside")], moreFields: #","attached_thread":true"#)
            }
        let codex = try StandInCodexDelete.install(in: home, forks: [(fork, parent)])
        let sessions = try home.adapter.discover()
        let store = sandbox.makeStore(
            listing: sessions, adapters: [CodexAdapter(codexDirectory: home.codexDirectory, deletionExecutableURL: codex)])

        store.delete(try #require(sessions.first { $0.sessionID == parent.threadID }))
        try await expectEventually { !store.isDeletingSessions }

        #expect(store.errorMessage?.contains("A branch of this session still uses it.") == true)
        #expect(store.conversations.count == sessions.count)
        #expect(Self.rolloutFiles(in: home).count == 2)
    }

    @Test(arguments: [false, true])
    func aSessionListedInTheOtherFormIsStillDeleted(wasCompressed: Bool) throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        var rollout = try home.startThread([.user("Hello")])
        if wasCompressed { rollout = try home.compress(rollout) }
        let listed = try #require(try home.listed(rollout))
        _ = wasCompressed ? try home.decompress(rollout) : try home.compress(rollout)
        #expect(!FileManager.default.fileExists(atPath: listed.sourceFile.path))

        try CodexConversationDeletion(codexDirectory: home.codexDirectory, executableURL: StandInCodexDelete.install(in: home)).delete(
            listed)

        #expect(Self.rolloutFiles(in: home).isEmpty)
    }

    @Test func aDeletionThatLeavesTheCompressedFileIsNotCalledDone() throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let listed = try #require(try home.listed(home.compress(home.startThread([.user("Hello")]))))
        let codex = try writeExecutableScript("#!/bin/sh\nexit 0\n", to: home.root.appendingPathComponent("codex"))

        #expect(throws: ConversationDeletionError.sourceStillPresent) {
            try CodexConversationDeletion(codexDirectory: home.codexDirectory, executableURL: codex).delete(listed)
        }
    }

    @Test func onlyCodexSessionsChangePlacesInTheDeletionOrder() {
        let ids = (1...3).map { "01a0000\($0)-4c77-75e2-bec8-ab638c1d2e3f" }
        let conversations = [
            Conversation.fixture(provider: .codex, sessionID: ids[0]), .fixture(provider: .claude, sessionID: "a"),
            .fixture(provider: .codex, sessionID: ids[2]), .fixture(provider: .codex, sessionID: ids[1]),
            .fixture(provider: .claude, sessionID: "b"),
        ]
        #expect(CodexForkDeletionOrder.forksFirst(conversations).map(\.sessionID) == [ids[2], "a", ids[1], ids[0], "b"])
    }

    static func rolloutFiles(in home: CodexThreadHome) -> [String] {
        let files =
            FileManager.default.enumerator(at: home.codexDirectory, includingPropertiesForKeys: nil)?.compactMap { $0 as? URL } ?? []
        return files.map(\.lastPathComponent).filter(CodexRolloutFileName.isRollout).sorted()
    }
}
