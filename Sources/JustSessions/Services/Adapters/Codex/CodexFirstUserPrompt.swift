import Foundation

enum CodexFirstUserPrompt {
    static let maximumByteCount = 262_144
    static let maximumLineCount = 80
    /// User messages that start with one of these hold context Codex adds itself, not something the user typed.
    static let injectedContextPrefixes = ["# AGENTS.md", "<environment_context>", "<user_instructions>"]

    static func find(in file: URL, upTo byteLimit: UInt64 = .max) -> String? {
        let byteCount = Int(min(UInt64(maximumByteCount), byteLimit))
        guard let start = CodexRolloutStream.start(of: file, maximumByteCount: byteCount) else { return nil }
        return find(amongLines: JSONLinesReader.nonEmptyLines(in: start))
    }

    /// A revert goes on in another rollout, so the thread's first prompt can be in an earlier one. A fork nothing was
    /// typed in yet opens with its parent's prompt.
    static func find(in file: URL, ofThread threadID: String, continuing ancestors: [CodexRolloutLineage.Ancestor]) -> String? {
        let ownAncestors = ancestors.prefix { $0.threadID == threadID }
        return firstPrompt(in: ownAncestors) ?? find(in: file) ?? firstPrompt(in: ancestors[ownAncestors.endIndex...])
    }

    private static func firstPrompt(in ancestors: ArraySlice<CodexRolloutLineage.Ancestor>) -> String? {
        for ancestor in ancestors.reversed() {
            if let prompt = find(in: ancestor.file, upTo: ancestor.byteCount) { return prompt }
        }
        return nil
    }

    static func find(amongLines lines: [Data]) -> String? {
        for line in lines.prefix(maximumLineCount) {
            guard let record = ConversationMetadata.object(from: line),
                record["type"] as? String == "response_item",
                let payload = record["payload"] as? [String: Any],
                payload["type"] as? String == "message",
                payload["role"] as? String == "user",
                let content = payload["content"] as? [[String: Any]]
            else { continue }
            for part in content where part["type"] as? String == "input_text" {
                guard let text = (part["text"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
                    !text.isEmpty,
                    !injectedContextPrefixes.contains(where: text.hasPrefix)
                else { continue }
                return text
            }
        }
        return nil
    }
}
