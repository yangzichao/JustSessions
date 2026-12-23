import Foundation
import Testing

@testable import JustSessions

@Suite(.serialized)
struct ClaudeMessageSearchMeasurements {
    static let runCount = 9
    static let targetByteCount = 64 << 20

    @Test func readingForSearch() async throws {
        guard SidebarInteractionMeasurements.isEnabled else { return }
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appendingPathComponent("session.jsonl")
        let recordCount = try ClaudeSessionFixture.write(to: file)
        let conversation = Conversation(
            provider: .claude, sessionID: "session", projectPath: "/tmp", suggestedTitle: "", updatedAt: .distantPast, sourceFile: file)

        var entryCount = try await SessionMessageTextReader.read(conversation).entries.count
        var wallTimes: [Duration] = []
        for _ in 0..<Self.runCount {
            let start = ContinuousClock.now
            entryCount = try await SessionMessageTextReader.read(conversation).entries.count
            wallTimes.append(ContinuousClock.now - start)
        }

        let scenario = "search read, Claude Code, \(Self.targetByteCount >> 20) MiB"
        perfReport(scenario, "records", recordCount)
        perfReport(scenario, "search entries", entryCount)
        perfReport(scenario, "median wall time", wallTimes.sorted()[Self.runCount / 2])
        perfReport(scenario, "fastest wall time", wallTimes.min()!)
    }

    enum ClaudeSessionFixture {
        static func write(to file: URL) throws -> Int {
            FileManager.default.createFile(atPath: file.path, contents: nil)
            let handle = try FileHandle(forWritingTo: file)
            defer { try? handle.close() }
            var writtenByteCount = 0
            var recordCount = 0
            var turn = 0
            while writtenByteCount < targetByteCount {
                let lines = self.turn(turn)
                let data = Data((lines.joined(separator: "\n") + "\n").utf8)
                try handle.write(contentsOf: data)
                writtenByteCount += data.count
                recordCount += lines.count
                turn += 1
            }
            return recordCount
        }

        private static func turn(_ number: Int) -> [String] {
            var lines = [record("user", content: #""Turn \#(number): please fix the naïve parser, 中文 too""#)]
            for call in 0..<8 {
                let reply = #"Step \#(call) with **bold words**:\n\n- read `parse()`\n- \#(filler(500))"#
                let editInput = #"{"file_path":"/tmp/File\#(call).swift","new_string":"\#(code(5_000))"}"#
                let editResult = #"{"type":"tool_result","tool_use_id":"t","content":"\#(code(16_000))"}"#
                lines.append(record("assistant", content: #"[{"type":"text","text":"\#(reply)"}]"#))
                lines.append(record("assistant", content: #"[{"type":"tool_use","id":"t","name":"Edit","input":\#(editInput)}]"#))
                lines.append(record("user", content: "[\(editResult)]", extra: toolUseResult))
                lines.append(#"{"type":"attachment","attachment":{"type":"hook","content":"\#(code(14_000))"},"uuid":"u"}"#)
            }
            return lines
        }

        private static let toolUseResult = {
            let hunks = Array(repeating: #"{"oldStart":1,"oldLines":7,"newStart":1,"newLines":9}"#, count: 12)
            return #","toolUseResult":{"structuredPatch":[\#(hunks.joined(separator: ","))]}"#
        }()

        private static func record(_ type: String, content: String, extra: String = "") -> String {
            let context = #""uuid":"u","timestamp":"2026-12-02T12:00:00.000Z","cwd":"/tmp","version":"2.1.300""#
            let message = #"{"role":"\#(type)","content":\#(content)}"#
            return #"{"parentUuid":"p","isSidechain":false,"type":"\#(type)","message":\#(message),\#(context)\#(extra)}"#
        }

        private static func code(_ byteCount: Int) -> String {
            let line = #"    let value = parse(\"text\", at: 42)\n"#
            return String(repeating: line, count: byteCount / line.utf8.count)
        }

        private static func filler(_ byteCount: Int) -> String {
            let words = "lorem ipsum dolor sit amet consectetur "
            return String(repeating: words, count: byteCount / words.utf8.count)
        }
    }
}
