import Foundation
import Testing

@testable import JustSessions

struct CompressedCodexSessionTextReaderTests {
    private static let recordCount = 400
    private static let tooLargeRecordByteCount = 40_000
    static let limits: [TranscriptPageLimits] = [
        SessionMessageTextReader.codexWholeSessionLimits,
        TranscriptPageLimits(targetEntryCount: 1, maximumRecordCount: 256, targetByteCount: 1 << 20),
        TranscriptPageLimits(targetEntryCount: 7, maximumRecordCount: 11, targetByteCount: 1 << 20, maximumRecordByteCount: 20_000),
        TranscriptPageLimits(targetEntryCount: 5_000, maximumRecordCount: 50_000, targetByteCount: 3_000),
    ]

    private static func lines() -> [CodexThreadLine] {
        var generator = SeededRandomNumberGenerator(seed: 0xC0DE)
        return (0..<recordCount).map { number in
            switch Int.random(in: 0..<11, using: &generator) {
            case 0: .user("Question \(number) 先写 lexer")
            case 1: .userWithImage("Screenshot \(number)")
            case 2, 3: .assistant("Reply \(number) with **bold** and `code`")
            case 4, 5, 6: .toolCall("swift test --filter Suite\(number)")
            case 7: .event("task_started")
            case 8: .assistant("Long \(number) " + String(repeating: "x", count: tooLargeRecordByteCount))
            case 9:
                CodexThreadLine(
                    type: "compacted",
                    payload: #"{"message":"","replacement_history":["\#(String(repeating: "z", count: tooLargeRecordByteCount))"]}"#)
            default:
                CodexThreadLine(
                    type: "response_item",
                    payload: #"{"type":"function_call_output","output":"\#(String(repeating: "y", count: tooLargeRecordByteCount))"}"#)
            }
        }
    }

    @Test(arguments: limits)
    func readsWhatThePlainSessionReads(limits: TranscriptPageLimits) async throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let plain = try home.startThread(Self.lines())
        let conversation = try #require(try home.listed(plain))
        let expected = try await SessionMessageTextReader.readInFull(conversation, keepsResumeState: false, limits: limits)

        let compressed = try home.compress(plain)
        let read = try #require(try CompressedCodexSessionTextReader.read(compressed.file, limits: limits))

        #expect(read.text == expected.text)
        #expect(!read.text.entries.isEmpty)
        #expect(read.decodedRecordCount == Self.recordCount + 1)
        #expect(read.sourceByteCount == UInt64(plain.lines.reduce(0) { $0 + $1.count }))
        #expect(try await SessionMessageTextReader.read(conversation, limits: limits) == expected.text)
    }

    @Test(arguments: CodexSessionShape.allCases)
    func leavesPlainSessionsAndThoseThatContinueAnotherOneToThePagedRead(shape: CodexSessionShape) throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let rollout = try shape.save(in: home)

        let read = try CompressedCodexSessionTextReader.read(rollout.file, limits: SessionMessageTextReader.codexWholeSessionLimits)

        #expect((read != nil) == (shape == .compressed))
    }

    @Test func aSessionFoundInItsOtherFormIsReadInTheOneItHasNow() async throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let plain = try home.startThread([.user("Plan the port"), .assistant("Here is the plan")])
        let compressed = try home.compress(plain)
        let limits = SessionMessageTextReader.codexWholeSessionLimits

        #expect(try CompressedCodexSessionTextReader.read(plain.file, limits: limits)?.text.entries.count == 2)

        _ = try home.goOn(with: compressed, [.user("Now port the lexer")])
        #expect(try CompressedCodexSessionTextReader.read(compressed.file, limits: limits) == nil)
    }

    @Test func aSessionCompressedSinceItsTextWasSavedIsReadInFullAndKeepsNoPlaceToResume() async throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let plain = try home.startThread([.user("Plan the port"), .assistant("Here is the plan")])
        let conversation = try #require(try home.listed(plain))
        let first = try await SessionMessageTextReader.readChanged(conversation, resuming: nil)
        let saved = SessionMessageTextCache.ResumableText(text: first.text, state: try #require(first.resumeState))

        _ = try home.compress(home.goOn(with: plain, [.user("Now port the lexer")]))
        let read = try await SessionMessageTextReader.readChanged(conversation, resuming: saved)

        #expect(read.text.entries.flatMap(\.segments) == ["Plan the port", "Here is the plan", "Now port the lexer"])
        #expect(!read.resumed)
        #expect(read.resumeState == nil)
    }

    @Test func aDamagedSessionFailsTheReadInsteadOfLosingItsEnd() async throws {
        let home = try CodexThreadHome()
        defer { home.remove() }
        let compressed = try home.compress(home.startThread(Self.lines()))
        let conversation = try #require(try home.listed(compressed))
        try Data(contentsOf: compressed.file).dropLast(20).write(to: compressed.file)

        await #expect(throws: ZstandardDecodingError.damaged) { try await SessionMessageTextReader.read(conversation) }
    }
}
