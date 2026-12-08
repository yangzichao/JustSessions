import Foundation
import JustSessionsPhoneProtocol

struct PhoneTmuxCommands: Sendable {
    static let pasteBufferName = "justsessions-phone"
    static let delayBeforeSubmitting: TimeInterval = 0.15
    static let maximumTextLength = 16_000

    let server: ThisMacTmuxServer

    func send(_ text: String, to sessionName: String) -> Bool {
        let target = Self.paneTarget(sessionName)
        let text = String(text.prefix(Self.maximumTextLength))
        guard
            server.run(["set-buffer", "-b", Self.pasteBufferName, "--", ThisMacTmuxServer.escapingCommandSeparator(text)]) != nil,
            server.run(["paste-buffer", "-p", "-d", "-b", Self.pasteBufferName, "-t", target]) != nil
        else { return false }
        Thread.sleep(forTimeInterval: Self.delayBeforeSubmitting)
        return server.run(["send-keys", "-t", target, "Enter"]) != nil
    }

    func press(_ key: PhoneQuickKey, in sessionName: String) -> Bool {
        server.run(["send-keys", "-t", Self.paneTarget(sessionName), key.tmuxKeyName]) != nil
    }

    func bottomLines(of sessionName: String, count: Int) -> [String]? {
        guard let output = server.run(["capture-pane", "-p", "-t", Self.paneTarget(sessionName)]) else { return nil }
        let lines = output.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        let trimmed = lines.reversed().drop { $0.trimmingCharacters(in: .whitespaces).isEmpty }.reversed()
        return Array(trimmed.suffix(count))
    }

    func layout(of sessionName: String) -> PhoneTmuxSessionLayout? {
        guard
            let output = server.run([
                "display-message", "-p", "-t", Self.paneTarget(sessionName), "#{session_attached} #{window_width} #{window_height}",
            ])
        else { return nil }
        return PhoneTmuxSessionLayout(displayMessageOutput: output)
    }

    func otherClientCount(in sessionName: String, besides clientTTYPath: String) -> Int? {
        guard let output = server.run(["list-clients", "-t", "=\(sessionName)", "-F", "#{client_tty}"]) else { return nil }
        return output.split(separator: "\n").filter { $0 != clientTTYPath[...] }.count
    }

    func setIgnoresSize(_ ignoresSize: Bool, forClient clientTTYPath: String) -> Bool {
        server.run(["refresh-client", "-t", clientTTYPath, "-f", ignoresSize ? "ignore-size" : "!ignore-size"]) != nil
    }

    static func paneTarget(_ sessionName: String) -> String {
        "=\(sessionName):"
    }
}

struct PhoneTmuxSessionLayout: Equatable, Sendable {
    let attachedClientCount: Int
    let windowSize: PhoneTerminalSize

    init(attachedClientCount: Int, windowSize: PhoneTerminalSize) {
        self.attachedClientCount = attachedClientCount
        self.windowSize = windowSize
    }

    init?(displayMessageOutput: String) {
        let fields = displayMessageOutput.split(whereSeparator: \.isWhitespace).compactMap { Int($0) }
        guard fields.count == 3, fields[1] > 0, fields[2] > 0 else { return nil }
        self.init(attachedClientCount: fields[0], windowSize: PhoneTerminalSize(columns: fields[1], rows: fields[2]))
    }
}
