import Foundation
import SQLite3

struct OpenCodeTranscriptReader {
    var maximumEntryCount = 2_000
    var maximumTextLength = 12_000
    static let undoneMessagesNoteText = "Later messages were undone; /redo in OpenCode restores them"

    func read(_ databaseFile: URL, sessionID: String) throws -> TranscriptContent {
        let database = try OpenCodeDatabase.open(databaseFile)
        defer { sqlite3_close(database) }
        try OpenCodeDatabase.execute("BEGIN", in: database)
        defer { try? OpenCodeDatabase.execute("ROLLBACK", in: database) }
        let index = try OpenCodeTranscriptIndex.read(sessionID: sessionID, in: database)
        let records = try OpenCodeTranscriptRecordReader(schema: index.schema, in: database)
        defer { records.close() }

        var builder = TranscriptBuilder(maximumEntryCount: maximumEntryCount, maximumTextLength: maximumTextLength)
        for messageID in index.messageIDs {
            try Task.checkCancellation()
            _ = try autoreleasepool { try records.appendMessage(id: messageID, to: &builder) }
        }
        if index.hasUndoneMessages { Self.appendUndoneMessagesNote(to: &builder) }
        return builder.build()
    }

    func append(_ message: OpenCodeTranscriptMessage, parts: [[String: Any]], to builder: inout TranscriptBuilder) {
        switch message.role {
        case .user:
            builder.append(.userMessage, text: userText(from: parts), timestamp: message.timestamp)
            if parts.contains(where: { $0["type"] as? String == "compaction" }) {
                builder.appendCompactionNote(timestamp: message.timestamp)
            }
        case .assistant:
            if !message.isCompactionSummary {
                for part in parts { appendAssistantPart(part, timestamp: message.timestamp, to: &builder) }
            }
            if let errorText = message.errorText {
                builder.append(.note, text: errorText, timestamp: message.timestamp)
            }
        }
    }

    static func appendUndoneMessagesNote(to builder: inout TranscriptBuilder) {
        builder.append(.note, text: undoneMessagesNoteText, timestamp: nil)
    }

    /// OpenCode adds synthetic text to a prompt, such as the contents of a file it mentions. An attachment the
    /// prompt mentions already shows as `@file` or `[Image 1]` in its text; others show as a label.
    private func userText(from parts: [[String: Any]]) -> String {
        parts.compactMap { part -> String? in
            switch part["type"] as? String {
            case "text": part["synthetic"] as? Bool == true ? nil : part["text"] as? String
            case "file": part["source"] is [String: Any] ? nil : attachmentLabel(for: part)
            default: nil
            }
        }.joined(separator: "\n\n")
    }

    private func attachmentLabel(for part: [String: Any]) -> String {
        OpenCodeAttachmentLabel.label(mime: part["mime"] as? String, fileName: part["filename"] as? String)
    }

    private func appendAssistantPart(_ part: [String: Any], timestamp: Date, to builder: inout TranscriptBuilder) {
        switch part["type"] as? String {
        case "text":
            builder.append(.assistantMessage, text: part["text"] as? String ?? "", timestamp: timestamp)
        case "tool":
            let input = (part["state"] as? [String: Any])?["input"] as? [String: Any] ?? [:]
            builder.append(
                .toolCall,
                text: ToolCallSummary.summary(toolName: part["tool"] as? String ?? "tool", arguments: input),
                timestamp: timestamp
            )
        default:
            break
        }
    }
}
