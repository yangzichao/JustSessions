import Foundation
import SQLite3

/// Counts finished replies, starting from the newest one counted before. A fork copies its parent's messages under new ids,
/// so when a reply started and what it used name it.
enum OpenCodeUsageReader {
    static func read(_ source: UsageSource, from position: UsageReadPosition?) throws -> UsageReading {
        let database = try OpenCodeDatabase.open(source.file)
        defer { sqlite3_close(database) }
        let statement = try OpenCodeDatabase.prepare(query(for: OpenCodeSchema.of(database)), in: database)
        defer { sqlite3_finalize(statement) }
        var newestCounted: Int64 = 0
        if case .databaseRow(let saved) = position { newestCounted = saved }
        OpenCodeDatabase.bind(source.sessionID, at: 1, in: statement)
        sqlite3_bind_int64(statement, 2, newestCounted)

        var collector = ResponseUsageCollector()
        while true {
            switch sqlite3_step(statement) {
            case SQLITE_ROW:
                newestCounted = max(newestCounted, sqlite3_column_int64(statement, 0))
                collector.add(response(in: statement))
            case SQLITE_DONE:
                return UsageReading(source: source, position: .databaseRow(newestCounted), responses: collector.responses)
            default: throw OpenCodeDatabaseError.unreadable
            }
        }
    }

    private static func query(for schema: OpenCodeSchema) -> String {
        let (table, order, model, replies) =
            switch schema {
            case .legacy: ("message", "time_created", "$.modelID", "json_extract(data, '$.role') = 'assistant'")
            case .sessionV2: ("session_message", "seq", "$.model.id", "type IN ('assistant', 'compaction')")
            }
        return """
            SELECT \(order), json_extract(data, '\(model)'), coalesce(json_extract(data, '$.time.created'), time_created),
                json_extract(data, '$.tokens.input'), json_extract(data, '$.tokens.output'),
                json_extract(data, '$.tokens.reasoning'), json_extract(data, '$.tokens.cache.read'),
                json_extract(data, '$.tokens.cache.write'), json_extract(data, '$.cost')
            FROM \(table)
            WHERE session_id = ? AND \(order) >= ? AND json_valid(data) AND \(replies)
                AND (json_extract(data, '$.time.completed') IS NOT NULL OR json_extract(data, '$.status') = 'completed')
            ORDER BY \(order)
            """
    }

    private static func response(in statement: OpaquePointer) -> ResponseUsage {
        let modelID = OpenCodeDatabase.text(statement, column: 1) ?? ""
        let startedAtMilliseconds = sqlite3_column_int64(statement, 2)
        let tokens = TokenCounts(
            uncachedInput: sqlite3_column_int64(statement, 3), cacheRead: sqlite3_column_int64(statement, 6),
            cacheWrite: sqlite3_column_int64(statement, 7),
            output: sqlite3_column_int64(statement, 4) + sqlite3_column_int64(statement, 5))
        let cost = sqlite3_column_double(statement, 8)
        let identity = [startedAtMilliseconds, tokens.uncachedInput, tokens.cacheRead, tokens.cacheWrite, tokens.output]
        return ResponseUsage(
            key: ResponseKey.key("opencode", modelID, identity.map(String.init).joined(separator: ",")),
            respondedAt: startedAtMilliseconds / 1_000,
            modelID: modelID,
            conditions: UsagePricingConditions(promptSize: .init(tokenCount: tokens.prompt), costIsRecorded: cost > 0),
            tokens: tokens,
            recordedCostInUSD: max(0, cost))
    }
}
