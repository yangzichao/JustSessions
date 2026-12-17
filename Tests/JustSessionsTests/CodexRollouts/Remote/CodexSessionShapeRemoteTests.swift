import Foundation
import Testing

@testable import JustSessions

@MainActor
struct CodexSessionShapeRemoteTests {
    @Test(arguments: CodexSessionShape.shapesAnSSHHostsCopyHolds)
    func anSSHHostsSessionListsReadsAndSearchesAsOneOnThisMac(shape: CodexSessionShape) async throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let rollout = try shape.save(in: home)
        let discovery = Self.discovery(of: home)

        let conversation = try #require(try discovery.discover(host: "devbox").first { $0.sessionID == rollout.threadID })

        #expect(conversation.host == .ssh("devbox"))
        #expect(conversation.suggestedTitle == shape.title)
        #expect(conversation.model == CodexSessionShape.model)
        #expect(conversation.sourceFile.lastPathComponent == rollout.file.lastPathComponent)
        let page = try await TranscriptPageSource(file: conversation.sourceFile, provider: .codex).read(.latest)
        #expect(page.entries.map(\.content) == CodexSessionShape.contents)
        let outline = try #require(try await ConversationOutlineReader(conversation).update())
        #expect(outline.blocks.count == CodexSessionShape.contents.count)
        let searched = try await SessionMessageTextReader.read(conversation).entries.flatMap(\.segments).joined(separator: "\n")
        #expect(searched.contains(CodexSessionShape.textBeforeTheFork) && searched.contains(CodexSessionShape.textAfterTheFork))
        #expect(!searched.contains(CodexSessionShape.textLeftBehind))
    }

    @Test func aForkOfAnArchivedSessionOnTheHostShowsWhatItHoldsItself() async throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let rollout = try CodexSessionShape.forkOfArchived.save(in: home)

        let conversation = try #require(try Self.discovery(of: home).discover(host: "devbox").first { $0.sessionID == rollout.threadID })

        #expect(conversation.suggestedTitle == CodexSessionShape.firstPromptAfterTheFork)
        #expect(try await TranscriptLoader.load(conversation).entries.map(\.content) == Array(CodexSessionShape.contents.suffix(3)))
    }

    @Test func theCopyFollowsTheHostBetweenBothForms() throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let discovery = Self.discovery(of: home)
        func copiedFiles() throws -> [String] {
            _ = try discovery.discover(host: "devbox")
            let mirror = discovery.mirror.mirrorDirectory(host: "devbox", provider: .codex)
            return (FileManager.default.enumerator(at: mirror, includingPropertiesForKeys: nil)?.compactMap { $0 as? URL } ?? [])
                .map(\.lastPathComponent).filter(CodexRolloutFileName.isRollout)
        }

        var rollout = try home.startThread([.user("Hello")])
        #expect(try copiedFiles() == [rollout.file.lastPathComponent])
        rollout = try home.compress(rollout)
        #expect(try copiedFiles() == [rollout.file.lastPathComponent])
        rollout = try home.goOn(with: rollout, [.user("More")])
        #expect(try copiedFiles() == [rollout.file.lastPathComponent])
    }

    @Test(arguments: CodexSessionShape.shapesAnSSHHostsCopyHolds)
    func deletingAnSSHHostsSessionRemovesItThereAndItsCopyHere(shape: CodexSessionShape) async throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let sandbox = try DeletionSandbox()
        defer { sandbox.remove() }
        let rollout = try shape.save(in: home)
        try StandInCodexDelete.install(in: home)
        let discovery = Self.discovery(of: home)
        let sessions = try discovery.discover(host: "devbox")
        let copy = discovery.mirror.mirrorDirectory(host: "devbox", provider: .codex)
        let store = sandbox.makeStore(
            listing: sessions, remoteDeletion: try Self.deletion(in: home, mirror: discovery.mirror))

        store.delete(try #require(sessions.first { $0.sessionID == rollout.threadID }))
        try await expectEventually { !store.isDeletingSessions }

        #expect(store.errorMessage == nil)
        #expect(!store.conversations.contains { $0.sessionID == rollout.threadID })
        for folder in [home.codexDirectory, copy] {
            let threadIDsLeft = CodexRolloutDirectory(codexDirectory: folder, checkCancellation: {}).sessionFiles
                .compactMap { CodexRolloutFileName($0.lastPathComponent)?.threadID }
            #expect(Set(threadIDsLeft) == Set(sessions.map(\.sessionID)).subtracting([rollout.threadID]))
        }
    }

    @Test func deletingAnSSHHostsParentWithItsForkDeletesTheForkFirst() async throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let sandbox = try DeletionSandbox()
        defer { sandbox.remove() }
        let parent = try home.compress(home.startThread([.user("Parent")]))
        let fork = try home.fork(parent, after: 2, then: [.user("Fork")])
        try StandInCodexDelete.install(in: home, forks: [(fork, parent)])
        let discovery = Self.discovery(of: home)
        let sessions = try discovery.discover(host: "devbox").sorted { $0.sessionID < $1.sessionID }
        let store = sandbox.makeStore(
            listing: sessions, remoteDeletion: try Self.deletion(in: home, mirror: discovery.mirror))

        store.deleteConversations(sessions)
        try await expectEventually { !store.isDeletingSessions }

        #expect(store.errorMessage == nil)
        #expect(StandInCodexDelete.threadsAskedToDelete(in: home) == [fork.threadID, parent.threadID])
        #expect(store.conversations.isEmpty)
    }

    @Test func anSSHHostsParentStaysListedWithTheReasonWhileItsForkIsLeft() async throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let sandbox = try DeletionSandbox()
        defer { sandbox.remove() }
        let parent = try home.compress(home.startThread([.user("Parent")]))
        let fork = try home.fork(parent, after: 2, then: [.user("Fork")])
        try StandInCodexDelete.install(in: home, forks: [(fork, parent)])
        let discovery = Self.discovery(of: home)
        let sessions = try discovery.discover(host: "devbox")
        let store = sandbox.makeStore(
            listing: sessions, remoteDeletion: try Self.deletion(in: home, mirror: discovery.mirror))

        store.delete(try #require(sessions.first { $0.sessionID == parent.threadID }))
        try await expectEventually { !store.isDeletingSessions }

        #expect(store.errorMessage?.contains("A branch of this session still uses it.") == true)
        #expect(store.conversations.count == 2)
    }

    private static func discovery(of home: CodexThreadHome) -> RemoteSessionDiscovery {
        RemoteSessionDiscovery(
            mirror: RemoteSessionMirror(
                cacheRoot: home.root.appendingPathComponent("cache"), hostAccess: .standIn(home: home.root.path)))
    }

    private static func deletion(in home: CodexThreadHome, mirror: RemoteSessionMirror) throws -> RemoteConversationDeletion {
        let binaryDirectory = home.root.appendingPathComponent("bin")
        let loginShell = try writeExecutableScript(
            "#!/bin/sh\nshift\nexec /bin/sh -c \"$1\"\n", to: binaryDirectory.appendingPathComponent("login-shell"))
        let environment = ["HOME": home.root.path, "SHELL": loginShell.path, "PATH": binaryDirectory.path + ":/usr/bin:/bin"]
        let runner = RemoteHostCommandRunner { _, command, _ in
            BoundedProcessRunner.result(
                ofExecutable: "/bin/sh", arguments: ["-c", command], environment: environment, includesStandardError: true, timeout: 60)
        }
        return RemoteConversationDeletion(runner: runner, mirror: mirror)
    }
}
