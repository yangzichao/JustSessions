import Foundation

/// Codex writes a `token_usage_record` for each response and, right after it, a `token_count` event with the same numbers.
/// Older versions write only the events, and a rollout that goes on after an upgrade starts with them.
struct CodexUsageLineParser: UsageLineParser {
    private var context: CodexUsageContext

    var codexContext: CodexUsageContext? { context }

    init(continuing context: CodexUsageContext?) {
        self.context = context ?? CodexUsageContext()
    }

    mutating func read(_ line: UnsafeRawBufferPointer, into collector: inout ResponseUsageCollector) {
        let kind = CodexUsageLine(line)
        switch kind {
        case .other: return
        case .tokenCount where context.hasUsageRecords: return
        case .sessionStart where context.projectPath != nil: return
        case .sessionStart, .turnContext, .threadSettings, .usageRecord, .tokenCount: break
        }
        JSONDocumentParser.withRoot(of: line) { record in
            guard let payload = record["payload"] else { return }
            switch kind {
            case .sessionStart: context.projectPath = payload["cwd"]?.string
            case .turnContext: context.modelID = payload["model"]?.string ?? context.modelID
            case .threadSettings: apply(payload["thread_settings"])
            case .usageRecord: countRecord(payload, in: record, into: &collector)
            case .tokenCount: countEvent(payload["info"], in: record, into: &collector)
            case .other: break
            }
        }
    }

    private mutating func apply(_ settings: BorrowedJSONValue?) {
        guard let settings else { return }
        context.modelID = settings["model"]?.string ?? context.modelID
        context.speed =
            switch settings["service_tier"]?.string {
            case "priority", "fast": .fast
            case "ultrafast": .ultrafast
            default: .standard
            }
    }

    private mutating func countRecord(
        _ payload: BorrowedJSONValue, in record: BorrowedJSONValue, into collector: inout ResponseUsageCollector
    ) {
        context.hasUsageRecords = true
        guard let responseID = payload["response_id"]?.string, let usage = payload["usage"] else { return }
        count(usage, modelID: payload["model"]?.string, key: ResponseKey.key("codex", responseID), in: record, into: &collector)
    }

    /// A fork repeats its parent's events with new timestamps but the same running totals, which name a response.
    private mutating func countEvent(
        _ info: BorrowedJSONValue?, in record: BorrowedJSONValue, into collector: inout ResponseUsageCollector
    ) {
        guard let info, let total = info["total_token_usage"], let usage = info["last_token_usage"] else { return }
        let counts = Self.numbers(in: total)
        guard counts != context.countedTotal else { return }
        context.countedTotal = counts
        let identity = (counts + Self.numbers(in: usage)).map(String.init).joined(separator: ",")
        count(usage, modelID: nil, key: ResponseKey.key("codex-total", identity), in: record, into: &collector)
    }

    private func count(
        _ usage: BorrowedJSONValue, modelID: String?, key: Int64, in record: BorrowedJSONValue, into collector: inout ResponseUsageCollector
    ) {
        guard let timestamp = record["timestamp"]?.string, let respondedAt = ISO8601TimestampParser.shared.date(from: timestamp)
        else { return }
        let input = usage.tokenCount("input_tokens")
        let cacheRead = min(usage.tokenCount("cached_input_tokens"), input)
        let cacheWrite = min(usage.tokenCount("cache_write_input_tokens"), input - cacheRead)
        collector.add(
            ResponseUsage(
                key: key,
                respondedAt: Int64(respondedAt.timeIntervalSince1970),
                modelID: modelID ?? context.modelID ?? "",
                conditions: UsagePricingConditions(promptSize: .init(tokenCount: input), speed: context.speed),
                tokens: TokenCounts(
                    uncachedInput: input - cacheRead - cacheWrite, cacheRead: cacheRead, cacheWrite: cacheWrite,
                    output: usage.tokenCount("output_tokens"))))
    }

    private static func numbers(in usage: BorrowedJSONValue) -> [Int64] {
        ["input_tokens", "cached_input_tokens", "output_tokens", "reasoning_output_tokens", "total_tokens"].map(usage.tokenCount)
    }
}
