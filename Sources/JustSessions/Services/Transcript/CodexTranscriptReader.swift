import Foundation

struct CodexTranscriptReader {
    var maximumEntryCount = 2_000
    var maximumTextLength = 12_000
    private static let chunkByteCount = 1 << 20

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
        try JSONLinesReader.forEachLine(inChunks: nextChunk) { append(line: $0, to: &builder) }
        return builder.build()
    }

    func append(line: Data, to builder: inout TranscriptBuilder) {
        switch CodexTranscriptLineFilter.verdict(on: line) {
        case .showsNothing: return
        case .showsCompactionNote(let timestamp): builder.appendCompactionNote(timestamp: timestamp)
        case .needsParsing: JSONDocumentParser.withRoot(of: line) { append($0, to: &builder) }
        }
    }

    func append(_ record: BorrowedJSONValue, to builder: inout TranscriptBuilder) {
        let timestamp = ConversationMetadata.date(record["timestamp"]?.string)
        let recordType = record["type"]?.string
        if recordType == "compacted" {
            builder.appendCompactionNote(timestamp: timestamp)
            return
        }
        guard recordType == "response_item", let payload = record["payload"], payload.isObject else { return }

        switch payload["type"]?.string {
        case "message":
            let content = payload["content"]?.objects ?? []
            switch payload["role"]?.string {
            case "user":
                builder.append(.userMessage, text: userText(from: content), timestamp: timestamp)
                for image in content.compactMap(Self.imageURL(from:)) {
                    builder.appendUserImage(TranscriptImage(base64Encoded: Self.base64(in: image)), timestamp: timestamp)
                }
            case "assistant":
                let text =
                    content
                    .compactMap { $0["type"]?.string == "output_text" ? $0["text"]?.string : nil }
                    .joined(separator: "\n\n")
                builder.append(.assistantMessage, text: text, timestamp: timestamp)
            default:
                return
            }
        case "function_call":
            let toolName = payload["name"]?.string ?? "tool"
            let summary = payload["arguments"]?.string.flatMap { arguments in
                JSONDocumentParser.withRoot(of: Data(arguments.utf8)) { ToolCallSummary.summary(toolName: toolName, arguments: $0) }
            }
            builder.append(.toolCall, text: summary ?? toolName, timestamp: timestamp)
        case "custom_tool_call":
            builder.append(
                .toolCall,
                text: ToolCallSummary.summary(
                    toolName: payload["name"]?.string ?? "tool",
                    freeformInput: payload["input"]?.string ?? ""
                ),
                timestamp: timestamp
            )
        default:
            return
        }
    }

    private func userText(from content: [BorrowedJSONValue]) -> String {
        content.compactMap { part -> String? in
            guard part["type"]?.string == "input_text" else { return nil }
            let text = (part["text"]?.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            // Codex sends AGENTS.md, environment context, and similar tagged blocks as user input.
            return text.hasPrefix("<") || text.hasPrefix("# AGENTS.md") ? nil : text
        }.joined(separator: "\n\n")
    }

    private static func imageURL(from part: BorrowedJSONValue) -> BorrowedJSONValue? {
        guard part["type"]?.string == "input_image", let url = part["image_url"],
            url.withUTF8({ $0.starts(with: "data:".utf8) && $0.contains(UInt8(ascii: ",")) }) == true
        else { return nil }
        return url
    }

    private static func base64(in url: BorrowedJSONValue) -> String {
        url.withUTF8 { utf8 in String(decoding: utf8.drop { $0 != UInt8(ascii: ",") }.dropFirst(), as: UTF8.self) } ?? ""
    }
}
