import Foundation

struct ClaudeUsageLineParser: UsageLineParser {
    private static let usageMarker = LineMarker("\"output_tokens\":", rareBytes: (UInt8(ascii: "_"), UInt8(ascii: "k")))

    func read(_ line: UnsafeRawBufferPointer, into collector: inout ResponseUsageCollector) {
        guard Self.usageMarker.isFound(in: line) else { return }
        JSONDocumentParser.withRoot(of: line) { record in
            guard record["type"]?.string == "assistant", let message = record["message"], let usage = message["usage"],
                let messageID = message["id"]?.string, let model = SessionModel(id: message["model"]?.string),
                let timestamp = record["timestamp"]?.string, let respondedAt = ISO8601TimestampParser.shared.date(from: timestamp)
            else { return }
            let cacheWrite = usage.tokenCount("cache_creation_input_tokens")
            let longLivedCacheWrite = min(usage["cache_creation"]?.tokenCount("ephemeral_1h_input_tokens") ?? 0, cacheWrite)
            let tokens = TokenCounts(
                uncachedInput: usage.tokenCount("input_tokens"),
                cacheRead: usage.tokenCount("cache_read_input_tokens"),
                cacheWrite: cacheWrite - longLivedCacheWrite,
                longLivedCacheWrite: longLivedCacheWrite,
                output: usage.tokenCount("output_tokens"))
            collector.add(
                ResponseUsage(
                    key: ResponseKey.key("claude", messageID),
                    respondedAt: Int64(respondedAt.timeIntervalSince1970),
                    modelID: model.id,
                    conditions: UsagePricingConditions(
                        promptSize: .init(tokenCount: tokens.prompt),
                        speed: usage["speed"]?.string == "fast" ? .fast : .standard,
                        runsOnlyInTheUS: usage["inference_geo"]?.string == "us"),
                    tokens: tokens,
                    webSearchCount: usage["server_tool_use"]?.tokenCount("web_search_requests") ?? 0))
        }
    }
}
