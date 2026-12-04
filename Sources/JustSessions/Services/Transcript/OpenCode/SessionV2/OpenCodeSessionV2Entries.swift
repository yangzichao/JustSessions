import Foundation

enum OpenCodeSessionV2Entries {
    static func append(_ message: OpenCodeSessionV2Message, to builder: inout TranscriptBuilder) {
        switch message.type {
        case "user":
            builder.append(.userMessage, text: userText(of: message.data), timestamp: message.timestamp)
        case "assistant":
            for item in message.content { appendAssistantContent(item, timestamp: message.timestamp, to: &builder) }
            if let errorText = errorText(message.data["error"]) {
                builder.append(.note, text: errorText, timestamp: message.timestamp)
            }
        case "compaction":
            builder.appendCompactionNote(timestamp: message.timestamp)
            if message.data["status"] as? String == "failed", let errorText = errorText(message.data["error"]) {
                builder.append(.note, text: errorText, timestamp: message.timestamp)
            }
        case "shell":
            let command = message.data["command"] as? String ?? ""
            builder.append(
                .toolCall, text: ToolCallSummary.summary(toolName: "shell", arguments: ["command": command]),
                timestamp: message.timestamp)
        default:
            break
        }
    }

    /// An attachment the prompt mentions already shows as `@file` or `[Image 1]` in its text; others show as a label.
    private static func userText(of data: [String: Any]) -> String {
        let files = data["files"] as? [[String: Any]] ?? []
        let labels = files.compactMap { file -> String? in
            guard !(file["mention"] is [String: Any]) else { return nil }
            return OpenCodeAttachmentLabel.label(mime: file["mime"] as? String, fileName: file["name"] as? String)
        }
        return ([data["text"] as? String ?? ""] + labels).joined(separator: "\n\n")
    }

    private static func appendAssistantContent(_ item: [String: Any], timestamp: Date, to builder: inout TranscriptBuilder) {
        switch item["type"] as? String {
        case "text":
            builder.append(.assistantMessage, text: item["text"] as? String ?? "", timestamp: timestamp)
        case "tool":
            let input = (item["state"] as? [String: Any])?["input"] as? [String: Any] ?? [:]
            builder.append(
                .toolCall, text: ToolCallSummary.summary(toolName: item["name"] as? String ?? "tool", arguments: input),
                timestamp: timestamp)
        default:
            break
        }
    }

    /// OpenCode 2 records a reply you interrupted as an error of type `aborted`, which is not a failure.
    private static func errorText(_ error: Any?) -> String? {
        guard let error = error as? [String: Any], let type = error["type"] as? String, type != "aborted" else { return nil }
        let message = error["message"] as? String
        return message.flatMap { $0.contains { !$0.isWhitespace } ? $0 : nil } ?? type
    }
}
