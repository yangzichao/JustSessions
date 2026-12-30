import Foundation
import Testing

@testable import JustSessions

struct LineExchangeTests {
    private func exchange(_ script: String, timeout: TimeInterval = 20) -> LineExchange {
        LineExchange(
            executablePath: "/bin/sh", arguments: ["-c", script], environment: ["PATH": "/usr/bin:/bin"],
            workingDirectory: FileManager.default.temporaryDirectory, timeout: timeout)
    }

    private func textAfterAnswer(_ line: Data) -> String? {
        let text = String(decoding: line, as: UTF8.self)
        return text.hasPrefix("answer ") ? String(text.dropFirst("answer ".count)) : nil
    }

    @Test func keepsTheInputOpenUntilTheAnswer() {
        let answerUnlessTheInputEnds =
            "read first; read second; echo starting; cat <&0 >/dev/null & sleep 0.3; kill -0 $! && echo answer $first $second; wait"
        #expect(exchange(answerUnlessTheInputEnds).answer(to: ["one", "two"], reading: textAfterAnswer) == "one two")
    }

    @Test func letsTheProcessEndByItself() throws {
        let folder = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("ended").path

        let answer = exchange("read line; echo answer $line; cat; echo done > '\(file)'").answer(to: ["one"], reading: textAfterAnswer)

        #expect(answer == "one")
        #expect(FileManager.default.fileExists(atPath: file))
    }

    @Test func aProcessThatEndsFirstGivesNoAnswer() {
        #expect(exchange("exit 1").answer(to: ["one"], reading: textAfterAnswer) == nil)
    }

    @Test func stopsWaitingAfterTheTimeout() {
        let startedAt = ContinuousClock.now
        #expect(exchange("exec sleep 60", timeout: 0.2).answer(to: ["one"], reading: textAfterAnswer) == nil)
        #expect(ContinuousClock.now - startedAt < .seconds(30))
    }
}
