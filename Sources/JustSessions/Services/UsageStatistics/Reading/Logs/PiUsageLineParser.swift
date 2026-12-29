import Foundation

/// A reply's usage is in its message; a compaction's and a branch summary's are in the entry itself, without a model.
struct PiUsageLineParser: UsageLineParser {
    private static let usageMarker = LineMarker("\"cacheRead\":", rareBytes: (UInt8(ascii: "R"), UInt8(ascii: "d")))
    private var latestModelID: String?

    mutating func read(_ line: UnsafeRawBufferPointer, into collector: inout ResponseUsageCollector) {
        guard Self.usageMarker.isFound(in: line) else { return }
        JSONDocumentParser.withRoot(of: line) { entry in
            let message = entry["message"]
            guard let usage = message?["usage"] ?? entry["usage"], let entryID = entry["id"]?.string,
                let timestamp = entry["timestamp"]?.string, let respondedAt = ISO8601TimestampParser.shared.date(from: timestamp)
            else { return }
            latestModelID = message?["model"]?.string ?? entry["model"]?.string ?? latestModelID
            let cacheWrite = usage.tokenCount("cacheWrite")
            let longLivedCacheWrite = min(usage.tokenCount("cacheWrite1h"), cacheWrite)
            let tokens = TokenCounts(
                uncachedInput: usage.tokenCount("input"), cacheRead: usage.tokenCount("cacheRead"),
                cacheWrite: cacheWrite - longLivedCacheWrite, longLivedCacheWrite: longLivedCacheWrite,
                output: usage.tokenCount("output"))
            let cost = usage["cost"]?["total"]?.number ?? 0
            collector.add(
                ResponseUsage(
                    key: ResponseKey.key("pi", entryID, timestamp),
                    respondedAt: Int64(respondedAt.timeIntervalSince1970),
                    modelID: latestModelID ?? "",
                    conditions: UsagePricingConditions(promptSize: .init(tokenCount: tokens.prompt), costIsRecorded: cost > 0),
                    tokens: tokens,
                    recordedCostInUSD: max(0, cost)))
        }
    }
}
