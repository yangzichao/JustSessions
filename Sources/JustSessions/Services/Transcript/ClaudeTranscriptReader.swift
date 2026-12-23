import Foundation

struct ClaudeTranscriptReader {
    var maximumEntryCount = 2_000
    var maximumTextLength = 12_000
    /// A subagent's own transcript, in its session's `subagents` folder, is all sidechain records. A session's
    /// transcript leaves out any it holds.
    var includesSidechains = false

    func read(_ file: URL) throws -> TranscriptContent {
        var builder = TranscriptBuilder(maximumEntryCount: maximumEntryCount, maximumTextLength: maximumTextLength)
        try JSONLinesReader.forEachLine(in: file) { line in
            JSONDocumentParser.withRoot(of: line) { append($0, to: &builder) }
        }
        return builder.build()
    }

    func append(_ record: BorrowedJSONValue, to builder: inout TranscriptBuilder) {
        let recordType = record["type"]?.string
        guard recordType == "user" || recordType == "assistant",
            includesSidechains || record["isSidechain"]?.isTrue != true,
            record["isMeta"]?.isTrue != true,
            let message = record["message"], message.isObject
        else { return }
        let timestamp = ConversationMetadata.date(record["timestamp"]?.string)

        if record["isCompactSummary"]?.isTrue == true {
            builder.appendCompactionNote(timestamp: timestamp)
        } else if recordType == "user" {
            builder.append(.userMessage, text: userText(from: message["content"]), timestamp: timestamp)
            for part in message["content"]?.objects ?? [] {
                switch part["type"]?.string {
                case "image":
                    if let base64 = Self.imageBase64(from: part) {
                        builder.appendUserImage(TranscriptImage(base64Encoded: base64.string ?? ""), timestamp: timestamp)
                    }
                case "tool_result":
                    for resultPart in part["content"]?.objects ?? [] {
                        if let base64 = Self.imageBase64(from: resultPart) {
                            builder.appendToolResultImage(TranscriptImage(base64Encoded: base64.string ?? ""), timestamp: timestamp)
                        }
                    }
                default:
                    continue
                }
            }
        } else if record["isApiErrorMessage"]?.isTrue == true {
            builder.append(.note, text: assistantParts(from: message["content"]).map(\.text).joined(separator: "\n"), timestamp: timestamp)
        } else {
            for part in assistantParts(from: message["content"]) {
                builder.append(part.kind, text: part.text, timestamp: timestamp)
            }
        }
    }

    private func userText(from content: BorrowedJSONValue?) -> String {
        if let text = content?.string { return visibleUserText(text) ?? "" }
        let parts = content?.objects ?? []
        return
            parts
            .compactMap { part in part["type"]?.string == "text" ? visibleUserText(part["text"]?.string ?? "") : nil }
            .joined(separator: "\n\n")
    }

    private static func imageBase64(from part: BorrowedJSONValue) -> BorrowedJSONValue? {
        guard part["type"]?.string == "image", let base64 = part["source"]?["data"], base64.isString else { return nil }
        return base64
    }

    /// Claude Code stores slash commands, shell escapes, and injected context as tagged user text.
    private func visibleUserText(_ text: String) -> String? {
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmedText.hasPrefix("<") else { return trimmedText }
        if let commandName = taggedValue("command-name", in: trimmedText) {
            let commandArguments = taggedValue("command-args", in: trimmedText) ?? ""
            return commandArguments.isEmpty ? commandName : "\(commandName) \(commandArguments)"
        }
        if let shellCommand = taggedValue("bash-input", in: trimmedText) {
            return "! \(shellCommand)"
        }
        return nil
    }

    private func taggedValue(_ tag: String, in text: String) -> String? {
        guard let start = text.range(of: "<\(tag)>"),
            let end = text.range(of: "</\(tag)>", range: start.upperBound..<text.endIndex)
        else { return nil }
        let value = text[start.upperBound..<end.lowerBound].trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    private func assistantParts(from content: BorrowedJSONValue?) -> [(kind: TranscriptBuilder.EntryKind, text: String)] {
        if let text = content?.string { return [(.assistantMessage, text)] }
        let parts = content?.objects ?? []
        return parts.compactMap { part in
            switch part["type"]?.string {
            case "text":
                return (.assistantMessage, part["text"]?.string ?? "")
            case "tool_use":
                return (.toolCall, ToolCallSummary.summary(toolName: part["name"]?.string ?? "Tool", arguments: part["input"]))
            default:
                return nil
            }
        }
    }
}
