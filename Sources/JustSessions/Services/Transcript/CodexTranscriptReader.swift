import Foundation

struct CodexTranscriptReader {
    var maximumEntryCount = 2_000
    var maximumTextLength = 12_000
    private static let chunkByteCount = 1 << 20
    private static let transcriptPayloadTypes: Set<String> = ["message", "function_call", "custom_tool_call"]

    func read(_ file: URL) throws -> TranscriptContent {
        var builder = TranscriptBuilder(maximumEntryCount: maximumEntryCount, maximumTextLength: maximumTextLength)
        var opener = CodexRolloutLogOpener()
        let log = try opener.open(file)
        var offset: UInt64 = 0
        let nextChunk = {
            let chunk = try log.read(at: offset, upToCount: Self.chunkByteCount)
            offset += UInt64(chunk.count)
            return chunk
        }
        try JSONLinesReader.forEachLine(inChunks: nextChunk) { line in
            guard Self.mightContainTranscriptItem(line),
                let record = ConversationMetadata.object(from: line)
            else { return }
            append(record, to: &builder)
        }
        return builder.build()
    }

    /// Checks the start of a line so events and tool outputs, usually most of a rollout's bytes,
    /// are skipped without JSON parsing. Only Codex's own layout is judged this way:
    /// `{"timestamp":…,"type":"…","payload":{"type":"…"`, where the record's `type` comes before anything nested
    /// (Codex puts an `ordinal` number between). Any other line is parsed.
    static func mightContainTranscriptItem(_ line: Data) -> Bool {
        let head = String(decoding: line.prefix(512), as: UTF8.self)
        guard head.hasPrefix("{\"timestamp\":"),
            let recordTypeMarker = head.range(of: ",\"type\":\""),
            !head[..<recordTypeMarker.lowerBound].dropFirst().contains(where: { $0 == "{" || $0 == "[" }),
            let recordType = plainStringValue(startingAt: recordTypeMarker.upperBound, in: head)
        else { return true }
        if recordType.value == "compacted" { return true }
        guard recordType.value == "response_item" else { return false }

        let payloadTypeMarker = ",\"payload\":{\"type\":\""
        let afterRecordType = head[recordType.end...]
        guard afterRecordType.hasPrefix(payloadTypeMarker),
            let payloadType = plainStringValue(
                startingAt: afterRecordType.dropFirst(payloadTypeMarker.count).startIndex,
                in: head
            )
        else { return true }
        return transcriptPayloadTypes.contains(payloadType.value)
    }

    private static func plainStringValue(startingAt start: String.Index, in text: String) -> (value: String, end: String.Index)? {
        guard let closingQuote = text[start...].firstIndex(of: "\""),
            !text[start..<closingQuote].contains("\\")
        else { return nil }
        return (String(text[start..<closingQuote]), text.index(after: closingQuote))
    }

    func append(_ record: [String: Any], to builder: inout TranscriptBuilder) {
        let timestamp = ConversationMetadata.date(record["timestamp"])
        if record["type"] as? String == "compacted" {
            builder.appendCompactionNote(timestamp: timestamp)
            return
        }
        guard record["type"] as? String == "response_item",
            let payload = record["payload"] as? [String: Any]
        else { return }

        switch payload["type"] as? String {
        case "message":
            let content = payload["content"] as? [[String: Any]] ?? []
            switch payload["role"] as? String {
            case "user":
                builder.append(.userMessage, text: userText(from: content), timestamp: timestamp)
                for base64 in content.compactMap(Self.imageBase64(from:)) {
                    builder.appendUserImage(TranscriptImage(base64Encoded: String(base64)), timestamp: timestamp)
                }
            case "assistant":
                let text =
                    content
                    .compactMap { $0["type"] as? String == "output_text" ? $0["text"] as? String : nil }
                    .joined(separator: "\n\n")
                builder.append(.assistantMessage, text: text, timestamp: timestamp)
            default:
                return
            }
        case "function_call":
            let arguments =
                (payload["arguments"] as? String)
                .flatMap { ConversationMetadata.object(from: Data($0.utf8)) } ?? [:]
            builder.append(
                .toolCall,
                text: ToolCallSummary.summary(toolName: payload["name"] as? String ?? "tool", arguments: arguments),
                timestamp: timestamp
            )
        case "custom_tool_call":
            builder.append(
                .toolCall,
                text: ToolCallSummary.summary(
                    toolName: payload["name"] as? String ?? "tool",
                    freeformInput: payload["input"] as? String ?? ""
                ),
                timestamp: timestamp
            )
        default:
            return
        }
    }

    private func userText(from content: [[String: Any]]) -> String {
        content.compactMap { part -> String? in
            guard part["type"] as? String == "input_text" else { return nil }
            let text = (part["text"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            // Codex sends AGENTS.md, environment context, and similar tagged blocks as user input.
            return text.hasPrefix("<") || text.hasPrefix("# AGENTS.md") ? nil : text
        }.joined(separator: "\n\n")
    }

    private static func imageBase64(from part: [String: Any]) -> Substring? {
        guard part["type"] as? String == "input_image",
            let url = part["image_url"] as? String, url.hasPrefix("data:"),
            let separator = url.firstIndex(of: ",")
        else { return nil }
        return url[url.index(after: separator)...]
    }
}
