import Foundation
import Testing

@testable import JustSessions

struct CodexSessionShapeListingTests {
    @Test(arguments: CodexSessionShape.allCases)
    func everyShapeIsOneRowWithItsTitleModelAndFolder(shape: CodexSessionShape) throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let rollout = try shape.save(in: home)

        let listed = try home.adapter.discover().filter { $0.sessionID == rollout.threadID }

        let conversation = try #require(listed.first)
        #expect(listed.count == 1)
        #expect(conversation.suggestedTitle == shape.title)
        #expect(conversation.model == CodexSessionShape.model)
        #expect(conversation.projectPath == home.projectPath)
        #expect(conversation.sourceFile.resolvingSymlinksInPath() == rollout.file.resolvingSymlinksInPath())
        #expect(home.adapter.arguments(for: conversation, action: .resume) == ["resume", rollout.threadID])
        #expect(home.adapter.arguments(for: conversation, action: .branch) == ["fork", rollout.threadID])
    }

    @Test(arguments: [false, true])
    func aForkWithoutATurnOfItsOwnTakesItsTitleAndModelFromItsParentUpToTheFork(isCompressed: Bool) throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let grandparent = try home.startThread([
            .model("gpt-6-astra", effort: "high"), .user("Plan the port"), .model("gpt-6-left-behind", effort: "high"),
        ])
        var parent = try home.fork(grandparent, after: 3, then: [.user("Left behind")])
        if isCompressed { parent = try home.compress(parent) }
        let fork = try home.fork(parent, after: 1, then: [])

        let conversation = try #require(try home.listed(fork))

        #expect(conversation.suggestedTitle == "Plan the port")
        #expect(conversation.model == SessionModel(id: "gpt-6-astra", effort: "high"))
    }

    @Test func compressingASessionMovesNothingInTheList() throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let rollouts = try (0..<3).map { try home.startThread([.user("Session \($0)")]) }
        let before = try home.adapter.discover().sorted { $0.sessionID < $1.sessionID }

        _ = try home.compress(rollouts[1])
        let after = try home.adapter.discover().sorted { $0.sessionID < $1.sessionID }

        #expect(after.map(\.id) == before.map(\.id))
        #expect(after.map(\.updatedAt) == before.map(\.updatedAt))
        #expect(after.map(\.suggestedTitle) == before.map(\.suggestedTitle))
        #expect(after.map { CodexRolloutFile.isCompressed($0.sourceFile) } == [false, true, false])
    }

    @Test func aSessionSavedInBothFormsIsListedOnceFromItsPlainFile() throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let rollout = try home.startThread([.user("Hello")])
        try ZstandardCompression.compress(Data(contentsOf: rollout.file)).write(to: CodexRolloutFile.compressedForm(of: rollout.file))

        let listed = try home.adapter.discover()

        #expect(listed.map(\.sessionID) == [rollout.threadID])
        #expect(listed.first.map { CodexRolloutFile.isCompressed($0.sourceFile) } == false)
    }

    @Test func aThreadRevertedTwiceIsListedFromItsLatestRollout() throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let original = try home.startThread([.user("First try"), .user("Left behind")])
        let reverted = try home.revert(original, to: 2, then: [.user("Second try")])
        let revertedAgain = try home.revert(reverted, to: 2, then: [.user("Third try")])
        _ = try home.compress(original)

        let listed = try home.adapter.discover()
        #expect(listed.map(\.sourceFile.lastPathComponent) == [revertedAgain.file.lastPathComponent])
        #expect(listed.map(\.suggestedTitle) == ["First try"])
    }

    @Test(arguments: [false, true])
    func aSpawnedAgentIsListedUnderItsParentInEitherForm(isCompressed: Bool) async throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let parent = try home.startThread([.user("Plan the port"), .assistant("Parent's answer")])
        let spawn =
            #","attached_thread":true,"source":{"subagent":{"thread_spawn":{"parent_thread_id":"\#(parent.threadID)","#
            + #""depth":1,"agent_path":"/root/decode_plan","agent_nickname":"Bohr"}}}"#
        var agent = try home.fork(parent, after: 3, then: [.user("Decode the plan")], moreFields: spawn)
        if isCompressed { agent = try home.compress(agent) }

        let conversation = try #require(try home.listed(agent))

        #expect(conversation.parentSessionID == parent.threadID)
        #expect(conversation.suggestedTitle == "Bohr \u{00B7} decode_plan")
        #expect(try await TranscriptLoader.load(conversation).entries.map(\.content) == [.userMessage("Decode the plan")])
    }
}
