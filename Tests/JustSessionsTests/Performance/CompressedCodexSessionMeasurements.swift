import Foundation
import Testing

@testable import JustSessions

@Suite(.serialized)
struct CompressedCodexSessionMeasurements {
    static let sessionCount = 20
    /// Codex's saved sessions shrink to about half; this fixture's messages alone would shrink to a thousandth.
    private static let screenshotCount = 100
    private static let screenshotByteCount = 200_000

    enum Form: String, CaseIterable {
        case plain, compressed
    }

    @Test(arguments: Form.allCases)
    func readingSessions(form: Form) async throws {
        guard SidebarInteractionMeasurements.isEnabled else { return }
        let home = try CodexThreadHome()
        defer { home.remove() }
        let scenario = "\(Self.sessionCount) Codex sessions of 53 MiB, \(form.rawValue)"
        try Self.saveSessions(in: home, form: form)
        let adapter = CodexAdapter(codexDirectory: home.codexDirectory)

        var start = ContinuousClock.now
        let conversation = try #require(try adapter.discover().first)
        perfReport(scenario, "first listing", ContinuousClock.now - start)
        start = .now
        #expect(try adapter.discover().count == Self.sessionCount)
        perfReport(scenario, "listing again", ContinuousClock.now - start)

        let size = try FileManager.default.attributesOfItem(atPath: conversation.sourceFile.path)[.size] as! Int
        perfReport(scenario, "one file", "\(size) bytes")
        perfReport(
            scenario, "opening its preview",
            try await Self.median {
                _ = try await TranscriptPageSource(file: conversation.sourceFile, provider: .codex).read(.latest)
            })
        perfReport(
            scenario, "reading its map", try await Self.median { _ = try await ConversationOutlineReader(conversation).update() })
        perfReport(
            scenario, "reading its search text", try await Self.median { _ = try await SessionMessageTextReader.read(conversation) })
        let source = TranscriptPageSource(file: conversation.sourceFile, provider: .codex)
        _ = try await source.read(.latest)
        perfReport(scenario, "the next page", try await Self.median { _ = try await source.read(.first) })
    }

    private static func saveSessions(in home: CodexThreadHome, form: Form) throws {
        let messages = home.root.appendingPathComponent("messages")
        try IncrementalMessageSearchMeasurements.RealisticFixture.write(to: messages)
        var contents = try Data(contentsOf: messages)
        for _ in 0..<screenshotCount {
            let bytes = Data(
                (0..<screenshotByteCount / 8).flatMap { _ in withUnsafeBytes(of: UInt64.random(in: .min ... .max), Array.init) })
            let line = CodexThreadLine(type: "event_msg", payload: #"{"type":"item_completed","image":"\#(bytes.base64EncodedString())"}"#)
            contents.append(Data(line.text(ordinal: 0).utf8))
        }
        for _ in 0..<sessionCount {
            let rollout = try home.startThread([.model("gpt-6-nova", effort: "low")])
            let data = Data(rollout.lines.joined()) + contents
            switch form {
            case .plain: try data.write(to: rollout.file)
            case .compressed:
                try ZstandardCompression.compress(data).write(to: CodexRolloutFile.compressedForm(of: rollout.file))
                try FileManager.default.removeItem(at: rollout.file)
            }
        }
    }

    private static func median(_ work: () async throws -> Void) async throws -> Duration {
        var times: [Duration] = []
        for _ in 0..<5 {
            let start = ContinuousClock.now
            try await work()
            times.append(ContinuousClock.now - start)
        }
        return times.sorted()[times.count / 2]
    }
}
