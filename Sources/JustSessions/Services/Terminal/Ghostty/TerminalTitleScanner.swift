import Foundation

/// Reads the titles a process sets, with `OSC 0` or `OSC 2`, out of a Ghostty tab's output. Ghostty ignores a title of
/// 256 bytes or more (`windowTitle` in its `src/termio/stream_handler.zig`), and Claude Code's relay on an SSH host
/// sends about 1,000; see `RemoteClaudeSessionTitle`.
struct TerminalTitleScanner {
    private enum State {
        case text
        case escape
        case operatingSystemCommand
        case titleCommand
        case title
    }

    static let maximumTitleByteCount = RemoteClaudeSessionTitle.maximumPayloadLength

    private static let escape: UInt8 = 0x1B
    private static let bell: UInt8 = 0x07
    private static let cancel: UInt8 = 0x18
    private static let substitute: UInt8 = 0x1A

    private var state = State.text
    private var titleBytes: [UInt8] = []

    mutating func titles(in output: ArraySlice<UInt8>) -> [String] {
        var titles: [String] = []
        var index = output.startIndex
        while index < output.endIndex {
            if state == .text {
                guard let escapeIndex = Self.firstEscape(in: output[index...]) else { break }
                index = escapeIndex
            }
            if let title = read(output[index]) { titles.append(title) }
            index += 1
        }
        return titles
    }

    private mutating func read(_ byte: UInt8) -> String? {
        switch state {
        case .text, .escape, .operatingSystemCommand, .titleCommand:
            state = stateAfter(byte)
            return nil
        case .title:
            switch byte {
            case Self.bell, Self.escape:
                state = byte == Self.escape ? .escape : .text
                return finishedTitle()
            case Self.cancel, Self.substitute:
                state = .text
            default:
                if titleBytes.count <= Self.maximumTitleByteCount { titleBytes.append(byte) }
            }
            return nil
        }
    }

    private mutating func stateAfter(_ byte: UInt8) -> State {
        switch (state, byte) {
        case (_, Self.escape): return .escape
        case (.escape, UInt8(ascii: "]")): return .operatingSystemCommand
        case (.operatingSystemCommand, UInt8(ascii: "0")), (.operatingSystemCommand, UInt8(ascii: "2")): return .titleCommand
        case (.titleCommand, UInt8(ascii: ";")):
            titleBytes.removeAll(keepingCapacity: true)
            return .title
        default: return .text
        }
    }

    private func finishedTitle() -> String? {
        titleBytes.count <= Self.maximumTitleByteCount ? String(bytes: titleBytes, encoding: .utf8) : nil
    }

    private static func firstEscape(in output: ArraySlice<UInt8>) -> Int? {
        output.withUnsafeBytes { bytes in
            guard let start = bytes.baseAddress, let found = memchr(start, Int32(escape), bytes.count) else { return nil }
            return output.startIndex + start.distance(to: UnsafeRawPointer(found))
        }
    }
}
