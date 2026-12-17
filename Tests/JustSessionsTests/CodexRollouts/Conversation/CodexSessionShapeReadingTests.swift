import Foundation
import Testing

@testable import JustSessions

struct CodexSessionShapeReadingTests {
    private static let smallPages = TranscriptPageLimits(targetEntryCount: 2, maximumRecordCount: 4)

    @Test(arguments: CodexSessionShape.allCases)
    func thePreviewShowsTheWholeConversation(shape: CodexSessionShape) async throws {
        let (home, conversation) = try Self.saved(shape)
        defer { home.remove() }

        let page = try await TranscriptPageSource(file: conversation.sourceFile, provider: .codex).read(.latest)

        #expect(page.entries.map(\.content) == CodexSessionShape.contents)
        #expect(Set(page.entries.map(\.id)).count == page.entries.count)
        #expect(page.entries.map(\.id) == page.entries.map(\.id).sorted())
    }

    @Test(arguments: CodexSessionShape.allCases)
    func scrollingUpAndDownPassesEveryMessageOnce(shape: CodexSessionShape) async throws {
        let (home, conversation) = try Self.saved(shape)
        defer { home.remove() }
        let source = TranscriptPageSource(file: conversation.sourceFile, provider: .codex, limits: Self.smallPages)

        var upward = [try await source.read(.latest)]
        while upward[0].hasEarlier { upward.insert(try await source.read(.before(upward[0].records.lowerBound)), at: 0) }
        var downward = [try await source.read(.first)]
        while downward.last!.hasLater { downward.append(try await source.read(.after(downward.last!.records.upperBound))) }

        for pages in [upward, downward] {
            #expect(pages.count > 2)
            #expect(Self.joiningToolCalls(pages.flatMap(\.entries).map(\.content)) == CodexSessionShape.contents)
        }
    }

    @Test(arguments: CodexSessionShape.allCases)
    func anExportHoldsTheWholeConversation(shape: CodexSessionShape) async throws {
        let (home, conversation) = try Self.saved(shape)
        defer { home.remove() }
        let selection = ConversationExportSelection(conversation: conversation, title: conversation.suggestedTitle)

        let document = try await ConversationExportDocument.load([selection])

        #expect(document.sessions[0].transcript.entries.map(\.content) == CodexSessionShape.contents)
        for format in [ConversationExportFormat.markdown, .plainText] {
            let text = try await document.text(in: format)
            #expect(text.contains(CodexSessionShape.textBeforeTheFork) && text.contains(CodexSessionShape.textAfterTheFork))
            #expect(!text.contains(CodexSessionShape.textLeftBehind))
        }
    }

    @Test(arguments: CodexSessionShape.allCases)
    func aPhoneIsSentTheWholeConversation(shape: CodexSessionShape) async throws {
        let (home, conversation) = try Self.saved(shape)
        defer { home.remove() }

        let messages = try #require(await PhoneTranscriptReader.latestMessages(from: PhoneTranscriptReader.makeSource(for: conversation)))

        #expect(
            messages.map(\.text) == [
                CodexSessionShape.firstPrompt, CodexSessionShape.textBeforeTheFork + " ✅", "What is in this screenshot?",
                "A red rectangle.",
                CodexSessionShape.firstPromptAfterTheFork, "shell · bash -lc swift build\nshell · bash -lc swift test",
                CodexSessionShape.textAfterTheFork + ".",
            ])
    }

    @Test(arguments: CodexSessionShape.allCases)
    func theConversationMapShowsTheWholeConversation(shape: CodexSessionShape) async throws {
        let (home, conversation) = try Self.saved(shape)
        defer { home.remove() }
        let reader = ConversationOutlineReader(conversation)

        let outline = try #require(try await reader.update())

        #expect(outline.blocks.map(\.kind) == [.user, .assistant, .user, .image, .assistant, .user, .toolRun, .assistant])
        #expect(outline.blocks.first?.snippet == CodexSessionShape.firstPrompt)
        #expect(try await reader.latestMessage()?.entry.content == .assistantMessage(CodexSessionShape.textAfterTheFork + "."))
        #expect(await !reader.hasChanged())
    }

    @Test(arguments: CodexSessionShape.allCases)
    func everyMessageOpensAtItsOwnPlace(shape: CodexSessionShape) async throws {
        let (home, conversation) = try Self.saved(shape)
        defer { home.remove() }
        let source = TranscriptPageSource(file: conversation.sourceFile, provider: .codex, limits: Self.smallPages)
        let blocks = try #require(try await ConversationOutlineReader(conversation).update()).blocks

        for (block, content) in zip(blocks, CodexSessionShape.contents) where block.isMessage {
            let page = try await source.read(.around(block.entryID))
            #expect(page.entries.first { $0.id == block.entryID }?.content == content)
        }
    }

    static func saved(_ shape: CodexSessionShape) throws -> (home: CodexThreadHome, conversation: Conversation) {
        let home = try CodexThreadHome()
        let rollout = try shape.save(in: home)
        return (home, try #require(try home.listed(rollout)))
    }

    private static func joiningToolCalls(_ contents: [TranscriptEntry.Content]) -> [TranscriptEntry.Content] {
        contents.reduce(into: []) { joined, content in
            if case .toolCalls(let added) = content, case .toolCalls(let shown) = joined.last {
                joined[joined.count - 1] = .toolCalls(shown + added)
            } else {
                joined.append(content)
            }
        }
    }
}
