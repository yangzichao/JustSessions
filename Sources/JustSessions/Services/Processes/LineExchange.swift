import Darwin
import Foundation

/// Sends lines to a process and reads its output until a line answers them. The process's input stays open until then:
/// Codex's app server exits at the end of its input, before it answers.
struct LineExchange {
    let executablePath: String
    let arguments: [String]
    let environment: [String: String]
    let workingDirectory: URL
    let timeout: TimeInterval

    private static let longestWaitForTheProcessToExitByItself: DispatchTimeInterval = .seconds(2)
    private static let pollMilliseconds: Int32 = 50

    func answer<Answer>(to requests: [String], reading answer: (Data) -> Answer?) -> Answer? {
        let input = Pipe()
        let output = Pipe()
        CloseOnExecDescriptor.mark(input.fileHandleForWriting.fileDescriptor)
        CloseOnExecDescriptor.mark(output.fileHandleForReading.fileDescriptor)
        // A write to a process that already ended fails instead of ending the app.
        _ = fcntl(input.fileHandleForWriting.fileDescriptor, F_SETNOSIGPIPE, 1)

        let process = Process()
        process.executableURL = URL(fileURLWithPath: executablePath)
        process.arguments = arguments
        process.environment = environment
        process.currentDirectoryURL = workingDirectory
        process.standardInput = input
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        let finished = DispatchSemaphore(value: 0)
        process.terminationHandler = { _ in finished.signal() }
        do { try process.run() } catch { return nil }
        let leadsItsOwnProcessGroup = process.leadsItsOwnProcessGroup
        defer {
            // At the end of its input Claude Code removes the record of its process; killed, it would leave it behind.
            try? input.fileHandleForWriting.close()
            if finished.wait(timeout: .now() + Self.longestWaitForTheProcessToExitByItself) == .timedOut {
                process.killWithTheChildrenItStarted(leadsItsOwnProcessGroup: leadsItsOwnProcessGroup)
            }
        }

        let message = Data(requests.map { $0 + "\n" }.joined().utf8)
        guard (try? input.fileHandleForWriting.write(contentsOf: message)) != nil else { return nil }
        return firstAnswer(from: output.fileHandleForReading.fileDescriptor, reading: answer)
    }

    private func firstAnswer<Answer>(from descriptor: Int32, reading answer: (Data) -> Answer?) -> Answer? {
        let deadline = ContinuousClock.now + .seconds(timeout)
        var unfinishedLine = Data()
        var bytes = [UInt8](repeating: 0, count: 64 << 10)
        while !Task.isCancelled, ContinuousClock.now < deadline {
            var pollDescriptor = pollfd(fd: descriptor, events: Int16(POLLIN), revents: 0)
            guard poll(&pollDescriptor, 1, Self.pollMilliseconds) > 0 else { continue }
            let byteCount = read(descriptor, &bytes, bytes.count)
            guard byteCount > 0 else { return nil }
            unfinishedLine.append(contentsOf: bytes[..<byteCount])
            while let lineEnd = unfinishedLine.firstIndex(of: UInt8(ascii: "\n")) {
                if let answer = answer(Data(unfinishedLine[..<lineEnd])) { return answer }
                unfinishedLine.removeSubrange(...lineEnd)
            }
        }
        return nil
    }
}
