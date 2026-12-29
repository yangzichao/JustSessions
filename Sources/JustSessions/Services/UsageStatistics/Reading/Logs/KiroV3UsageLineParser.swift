import Foundation

/// Kiro records credits, not tokens.
struct KiroV3UsageLineParser: UsageLineParser {
    private static let usageMarker = LineMarker("\"usage_summary\"", rareBytes: (UInt8(ascii: "_"), UInt8(ascii: "y")))

    func read(_ line: UnsafeRawBufferPointer, into collector: inout ResponseUsageCollector) {
        guard Self.usageMarker.isFound(in: line) else { return }
        JSONDocumentParser.withRoot(of: line) { event in
            guard let payload = event["payload"], payload["type"]?.string == "usage_summary",
                let summaries = payload["promptTurnSummaries"]?.elements, let eventID = event["id"]?.string,
                let timestamp = event["timestamp"]?.string, let respondedAt = ISO8601TimestampParser.shared.date(from: timestamp)
            else { return }
            let credits = summaries.filter(KiroCredits.isInCredits).compactMap { $0["usage"]?.number }.reduce(0, +)
            collector.add(
                ResponseUsage(
                    key: ResponseKey.key("kiro", eventID, timestamp), respondedAt: Int64(respondedAt.timeIntervalSince1970),
                    modelID: "", conditions: UsagePricingConditions(promptSize: .upTo100K), credits: max(0, credits)))
        }
    }
}
