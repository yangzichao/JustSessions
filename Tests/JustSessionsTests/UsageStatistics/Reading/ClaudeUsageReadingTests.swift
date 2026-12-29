import Foundation
import Testing

@testable import JustSessions

struct ClaudeUsageReadingTests {
    private let folder: URL
    private let source: UsageSource

    init() throws {
        folder = try makeTemporaryDirectory()
        source = .fixture(.claude, file: folder.appendingPathComponent("session.jsonl"))
    }

    private func write(_ lines: String...) throws {
        try Data(lines.joined().utf8).write(to: source.file)
    }

    @Test func aReplyWrittenOncePerContentBlockIsCountedOnceWithItsFinalCounts() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        try write(
            ClaudeUsageLine.prompt("Fix the build"), ClaudeUsageLine.reply("msg_1", output: 3),
            ClaudeUsageLine.reply("msg_1", at: "2026-12-01T10:00:05.000Z", output: 250),
            ClaudeUsageLine.reply("msg_2", input: 5, cacheRead: 700, cacheWrite: 40, longLivedCacheWrite: 60, output: 9))

        let responses = try source.read().responses

        #expect(responses.count == 2)
        #expect(responses[0].tokens == TokenCounts(uncachedInput: 100, output: 250))
        #expect(responses[0].respondedAt == 1_796_119_200)
        #expect(responses[1].tokens == TokenCounts(uncachedInput: 5, cacheRead: 700, cacheWrite: 40, longLivedCacheWrite: 60, output: 9))
        #expect(responses[1].modelID == "claude-opus-5-6")
    }

    @Test func fastModeUSOnlyInferenceAndWebSearchesAreKept() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        try write(
            ClaudeUsageLine.reply(
                "msg_1", input: 150_000,
                moreUsage: #","speed":"fast","inference_geo":"us","server_tool_use":{"web_search_requests":3}"#))

        let response = try #require(try source.read().responses.first)

        #expect(response.conditions == UsagePricingConditions(promptSize: .upTo200K, speed: .fast, runsOnlyInTheUS: true))
        #expect(response.webSearchCount == 3)
    }

    @Test func messagesNoModelWroteAndQuotedUsageAreNotCounted() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        try write(
            ClaudeUsageLine.reply("msg_1", model: "<synthetic>"), ClaudeUsageLine.prompt(#"\"output_tokens\": 5"#),
            #"{"type":"user","toolUseResult":{"usage":{"output_tokens":12}}}"# + "\n", "not JSON \"output_tokens\":\n")

        #expect(try source.read().responses.isEmpty)
    }

    @Test func readingGoesOnAfterTheLastCompleteLine() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        let first = ClaudeUsageLine.reply("msg_1")
        let second = ClaudeUsageLine.reply("msg_2")
        try write(first, String(second.prefix(second.count / 2)))

        let firstReading = try source.read()
        #expect(firstReading.responses.count == 1)
        #expect(firstReading.offset == Int64(first.utf8.count))

        try source.file.append(String(second.dropFirst(second.count / 2)) + ClaudeUsageLine.reply("msg_3"))
        let secondReading = try source.read(from: firstReading.position)

        #expect(secondReading.responses.map(\.key) == ["msg_2", "msg_3"].map { ResponseKey.key("claude", $0) })
    }

    @Test func aLastLineWithoutALineBreakIsCountedAndReadAgain() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        try write(String(ClaudeUsageLine.reply("msg_1").dropLast()))

        let reading = try source.read()

        #expect(reading.responses.count == 1)
        #expect(reading.offset == 0)
    }

    @Test(arguments: [true, false])
    func aFileWrittenAnewIsReadFromItsStart(isShorter: Bool) throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        try write(ClaudeUsageLine.prompt("one"), ClaudeUsageLine.reply("msg_1"))
        let position = try source.read().position

        if isShorter {
            try write(ClaudeUsageLine.reply("msg_9"))
        } else {
            try write(ClaudeUsageLine.prompt("two"), ClaudeUsageLine.reply("msg_9"), ClaudeUsageLine.prompt("more"))
        }

        #expect(try source.read(from: position).responses.map(\.key) == [ResponseKey.key("claude", "msg_9")])
    }

    @Test func aLineLongerThanTheReadBufferIsRead() throws {
        defer { try? FileManager.default.removeItem(at: folder) }
        try write(
            ClaudeUsageLine.prompt(String(repeating: "image ", count: 600_000)), ClaudeUsageLine.reply("msg_1"),
            ClaudeUsageLine.prompt(String(repeating: "x", count: 1 << 20)), ClaudeUsageLine.reply("msg_2"))

        #expect(try source.read().responses.count == 2)
    }
}
