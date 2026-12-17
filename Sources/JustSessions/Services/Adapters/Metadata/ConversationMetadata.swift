import Foundation

enum ConversationMetadata {
    static let untitledConversationTitle = "Untitled conversation"
    static let maximumTitleLength = 120

    static func date(_ value: Any?) -> Date? {
        guard let text = value as? String else { return nil }
        return ISO8601TimestampParser.shared.date(from: text)
    }

    static func object(from line: Data) -> [String: Any]? {
        try? JSONSerialization.jsonObject(with: line) as? [String: Any]
    }

    static func firstLine(of file: URL, maxBytes: Int = 65_536) -> [String: Any]? {
        guard let handle = try? FileHandle(forReadingFrom: file) else { return nil }
        defer { try? handle.close() }
        return (try? handle.read(upToCount: maxBytes)).flatMap(firstLine(in:))
    }

    static func firstLine(in start: Data) -> [String: Any]? {
        guard let newline = start.firstIndex(of: UInt8(ascii: "\n")) else { return nil }
        return object(from: Data(start[..<newline]))
    }

    static func fileModificationDate(_ file: URL) -> Date {
        (try? file.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? .distantPast
    }

    static func isValidSessionID(_ value: String) -> Bool {
        UUID(uuidString: value) != nil
    }

    static func cleanTitle(_ rawTitle: String?, fallback: String) -> String {
        guard let firstLine = rawTitle.flatMap(firstNonBlankLine(of:)), !firstLine.hasPrefix("<") else { return fallback }
        return String(firstLine.prefix(maximumTitleLength))
    }

    static func holdsTitle(_ text: String) -> Bool {
        firstNonBlankLine(of: text).map { !$0.hasPrefix("<") } ?? false
    }

    private static func firstNonBlankLine(of text: String) -> String? {
        let scalars = text.unicodeScalars
        var lineStart = scalars.startIndex
        while lineStart < scalars.endIndex {
            let lineEnd = scalars[lineStart...].firstIndex(where: CharacterSet.newlines.contains) ?? scalars.endIndex
            let line = String(Substring(scalars[lineStart..<lineEnd])).trimmingCharacters(in: .whitespacesAndNewlines)
            if !line.isEmpty { return line }
            guard lineEnd < scalars.endIndex else { return nil }
            lineStart = scalars.index(after: lineEnd)
        }
        return nil
    }
}
