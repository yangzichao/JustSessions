import Foundation

/// Kiro rewrites the session's JSON file, which holds what each turn was charged, after every turn.
enum KiroClassicUsageReader {
    private static let automaticModelID = "auto"

    static func responses(in source: UsageSource) throws -> [ResponseUsage] {
        let state = try Data(contentsOf: source.file, options: .mappedIfSafe)
        return JSONDocumentParser.withRoot(of: state) { session in
            let sessionState = session["session_state"]
            let modelID = sessionState?["rts_model_state"]?["model_info"]?["model_id"]?.string ?? automaticModelID
            let turns = sessionState?["conversation_metadata"]?["user_turn_metadatas"]?.elements ?? []
            var collector = ResponseUsageCollector()
            for (index, turn) in turns.enumerated() {
                let credits = (turn["metering_usage"]?.elements ?? []).filter(KiroCredits.isInCredits)
                    .compactMap { $0["value"]?.number }.reduce(0, +)
                let endedAt = turn["end_timestamp"]?.string.flatMap { ISO8601TimestampParser.shared.date(from: $0) }
                collector.add(
                    ResponseUsage(
                        key: ResponseKey.key("kiro", source.sessionID, String(index)),
                        respondedAt: Int64(endedAt?.timeIntervalSince1970 ?? source.version.modifiedAt),
                        modelID: modelID, conditions: UsagePricingConditions(promptSize: .upTo100K), credits: max(0, credits)))
            }
            return collector.responses
        } ?? []
    }
}
