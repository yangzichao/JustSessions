import Foundation
import Testing

@testable import JustSessions

@MainActor
@Suite(.serialized)
struct CodexSessionShapeSearchTests {
    private let user = UUID()

    @Test func aSearchFindsWhatEachShapeShowsAndNothingItLeftBehind() async throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let threadIDs = try CodexSessionShape.allCases.map { try $0.save(in: home).threadID }
        let sessions = try home.adapter.discover().filter { threadIDs.contains($0.sessionID) }
        #expect(sessions.count == CodexSessionShape.allCases.count)
        let indexer = makeIndexer(in: home)
        defer { indexer.endUse(by: user) }

        indexer.beginUse(by: user)
        await indexer.update(with: sessions, for: user)
        try await expectEventually(timeout: .seconds(120)) { indexer.revision > 0 && indexer.progress == nil }

        for text in [CodexSessionShape.textBeforeTheFork, CodexSessionShape.textAfterTheFork] {
            let found = try await matches(text, in: indexer)
            #expect(Set(found.keys) == Set(sessions.map(\.id)))
            for session in sessions {
                let match = try #require(found[session.id])
                let page = try await TranscriptPageSource(file: session.sourceFile, provider: .codex).read(.around(match.entryID))
                #expect(page.entries.first.map { TranscriptSearchSegments.texts(in: $0).joined().contains(text) } == true)
            }
        }
        #expect(try await matches(CodexSessionShape.textLeftBehind, in: indexer).isEmpty)
    }

    @Test func aCompressedSessionThatGoesOnIsFoundByItsNewMessage() async throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let compressed = try home.compress(home.startThread([.user("Plan the port"), .assistant("Here is the plan")]))
        let indexer = makeIndexer(in: home)
        defer { indexer.endUse(by: user) }
        indexer.beginUse(by: user)
        await indexer.update(with: try home.adapter.discover(), for: user)
        try await expectEventually(timeout: .seconds(120)) { indexer.revision > 0 && indexer.progress == nil }
        let revision = indexer.revision

        _ = try home.goOn(with: compressed, [.user("Now port the lexer")])
        await indexer.update(with: try home.adapter.discover(), for: user)
        try await expectEventually(timeout: .seconds(120)) { indexer.revision > revision && indexer.progress == nil }

        #expect(try await matches("port the lexer", in: indexer).count == 1)
        #expect(try await matches("here is the plan", in: indexer).count == 1)
    }

    @Test func aForkThatGoesOnReadsOnlyWhatIsNew() async throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let limits = TranscriptPageLimits(targetEntryCount: 3, maximumRecordCount: 6, targetByteCount: 1 << 20)
        let parent = try home.compress(home.startThread((0..<20).map { .assistant("Parent \($0)") }))
        var fork = try home.fork(parent, after: 16, then: (0..<8).map { .assistant("Fork \($0)") })
        let conversation = try #require(try home.listed(fork))
        let first = try await SessionMessageTextReader.readChanged(conversation, resuming: nil, limits: limits)
        var saved = SessionMessageTextCache.ResumableText(text: first.text, state: try #require(first.resumeState))

        for number in 8..<14 {
            fork = try home.goOn(with: fork, [.assistant("Fork \(number)")])
            let read = try await SessionMessageTextReader.readChanged(conversation, resuming: saved, limits: limits)
            #expect(read.resumed)
            #expect(read.decodedRecordCount <= limits.maximumRecordCount * 2)
            #expect(read.text == (try await SessionMessageTextReader.read(conversation, limits: limits)))
            #expect(read.text.entries.flatMap(\.segments) == (0..<15).map { "Parent \($0)" } + (0...number).map { "Fork \($0)" })
            let state = try #require(read.resumeState)
            #expect(state.isConsistent(with: read.text))
            saved = SessionMessageTextCache.ResumableText(text: read.text, state: state)
        }
    }

    private func makeIndexer(in home: CodexThreadHome) -> SessionMessageIndexer {
        let indexer = SessionMessageIndexer(
            index: SessionMessageIndex(cache: SessionMessageTextCache(directory: home.root.appendingPathComponent("Cache"))))
        indexer.publishInterval = .zero
        return indexer
    }

    private func matches(_ text: String, in indexer: SessionMessageIndexer) async throws -> [String: SessionMessageMatch] {
        try await indexer.index.matches(for: try #require(SessionMessageQuery(text)))
    }
}
