import Foundation
import Testing

@testable import JustSessions

/// Codex compresses a session it hasn't used for a while, and makes it plain again to go on with it.
struct CodexRolloutFormChangeTests {
    private let lines: [CodexThreadLine] = (0..<30).map { $0.isMultiple(of: 2) ? .user("Ask \($0)") : .assistant("Reply \($0)") }

    @Test func anOpenPreviewFollowsACompressedSessionThatGoesOn() async throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let compressed = try home.compress(home.startThread(lines))
        let conversation = try #require(try home.listed(compressed))
        let source = TranscriptPageSource(file: conversation.sourceFile, provider: .codex)
        let before = try await source.read(.latest)

        let plain = try home.goOn(with: compressed, [.user("One more thing")])
        let after = try await source.read(.latest, refreshIndex: true)

        #expect(!FileManager.default.fileExists(atPath: conversation.sourceFile.path))
        #expect(after.entries.prefix(before.entries.count).map(\.id) == before.entries.map(\.id))
        #expect(after.entries.last?.content == .userMessage("One more thing"))

        _ = try home.compress(plain)
        let compressedAgain = try await source.read(.latest, refreshIndex: true)
        #expect(compressedAgain.entries.map(\.id) == after.entries.map(\.id))
        #expect(compressedAgain.entries.map(\.content) == after.entries.map(\.content))
    }

    @MainActor
    @Test func aRefreshThatFindsTheOtherFormKeepsWhatThePreviewShows() async throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let compressed = try home.compress(home.startThread(lines))
        let model = TranscriptPagingModel()
        model.refresh(try #require(try home.listed(compressed)), position: nil)
        try await expectEventually { !model.isLoading && model.transcript != nil }
        let shown = try #require(model.transcript?.entries.map(\.id))

        let plain = try home.goOn(with: compressed, [.user("One more thing")])
        model.refresh(try #require(try home.listed(plain)), position: .startOfEntry(shown[3]))
        #expect(model.transcript?.entries.map(\.id) == shown)
        try await expectEventually { !model.isLoading }

        #expect(model.transcript?.entries.last?.content == .userMessage("One more thing"))
        #expect(model.restorationPosition == .startOfEntry(shown[3]))
    }

    @Test func theConversationMapFollowsACompressedSessionThatGoesOn() async throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let compressed = try home.compress(home.startThread(lines))
        let reader = ConversationOutlineReader(try #require(try home.listed(compressed)))
        let before = try #require(try await reader.update())

        _ = try home.goOn(with: compressed, [.user("One more thing")])

        #expect(await reader.hasChanged())
        let after = try #require(try await reader.update())
        #expect(after.blocks.dropLast().map(\.entryID) == before.blocks.map(\.entryID))
        #expect(after.blocks.last?.snippet == "One more thing")
    }

    @Test func aForkKeepsItsMessageIdsWhenItsParentIsCompressedOrLost() async throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let parent = try home.startThread(lines)
        let fork = try home.fork(parent, after: 11, then: [.user("Another way"), .assistant("Done another way")])
        let conversation = try #require(try home.listed(fork))
        func entries() async throws -> [TranscriptEntry] {
            try await TranscriptPageSource(file: conversation.sourceFile, provider: .codex).read(.latest).entries
        }
        let whole = try await entries()
        #expect(whole.count == 12)

        let compressedParent = try home.compress(parent)
        #expect(try await entries().map(\.id) == whole.map(\.id))

        try FileManager.default.removeItem(at: compressedParent.file)
        #expect(try await entries().map(\.id) == whole.suffix(2).map(\.id))
        #expect(whole.suffix(2).map(\.id) == [1, 2].map { TranscriptPageIdentity.entryID(record: $0, part: 0) })
    }

    @Test func manySmallPagesOfACompressedSessionDecompressItOnce() throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let compressed = try home.compress(home.startThread(lines))
        var opener = CodexRolloutLogOpener()
        let fingerprint = try opener.open(compressed.file).fingerprint()

        // Same size and date, so only a second decompression would notice.
        let handle = try FileHandle(forWritingTo: compressed.file)
        let modifiedAt = try FileManager.default.attributesOfItem(atPath: compressed.file.path)[.modificationDate]
        try handle.write(contentsOf: Data(repeating: 0, count: 8))
        try handle.close()
        try FileManager.default.setAttributes([.modificationDate: modifiedAt as Any], ofItemAtPath: compressed.file.path)

        #expect(try opener.open(compressed.file).fingerprint() == fingerprint)
    }
}
