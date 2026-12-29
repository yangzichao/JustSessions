import Foundation
import SQLite3

/// Reads the newest row again, which Antigravity may still have been writing.
enum AntigravityUsageReader {
    static func read(_ source: UsageSource, from position: UsageReadPosition?) throws -> UsageReading {
        let database = try AntigravityDatabase.open(source.file)
        defer { sqlite3_close(database) }
        var newestRow: Int64 = 0
        if case .databaseRow(let saved) = position { newestRow = saved }
        var statement: OpaquePointer?
        guard
            sqlite3_prepare_v2(database, "SELECT idx, data FROM gen_metadata WHERE idx >= ? ORDER BY idx", -1, &statement, nil)
                == SQLITE_OK,
            let statement
        else { return UsageReading(source: source, position: .startOver, responses: []) }
        defer { sqlite3_finalize(statement) }
        sqlite3_bind_int64(statement, 1, newestRow)

        var collector = ResponseUsageCollector()
        while true {
            switch sqlite3_step(statement) {
            case SQLITE_ROW:
                newestRow = sqlite3_column_int64(statement, 0)
                if let generation = AntigravityDatabase.blob(statement, column: 1).flatMap(AntigravityGeneration.init) {
                    collector.add(generation.response(inRow: newestRow, of: source))
                }
            case SQLITE_DONE:
                return UsageReading(source: source, position: .databaseRow(newestRow), responses: collector.responses)
            default: throw AntigravityDatabaseError.unreadable
            }
        }
    }
}

/// The fields of a `gen_metadata` row, as Antigravity CLI 1.6.0 writes them.
private struct AntigravityGeneration {
    private let modelName: String
    private let tokens: TokenCounts
    private let respondedAt: Int64?

    init?(_ data: Data) {
        guard let generation = AntigravityProtobuf.bytes(in: data, at: [1]),
            let usage = AntigravityProtobuf.bytes(in: generation, at: [4])
        else { return nil }
        func count(_ field: UInt64) -> Int64 {
            Int64(clamping: AntigravityProtobuf.integer(in: usage, field: field) ?? 0)
        }
        tokens = TokenCounts(uncachedInput: count(2), cacheRead: count(5), output: count(3))
        modelName =
            AntigravityProtobuf.text(in: generation, at: [21]) ?? AntigravityProtobuf.text(in: generation, at: [19]) ?? ""
        respondedAt = AntigravityProtobuf.bytes(in: generation, at: [9, 4])
            .flatMap { AntigravityProtobuf.integer(in: $0, field: 1) }.map { Int64(clamping: $0) }
    }

    func response(inRow row: Int64, of source: UsageSource) -> ResponseUsage {
        ResponseUsage(
            key: ResponseKey.key("antigravity", source.sessionID, String(row)),
            respondedAt: respondedAt ?? Int64(source.version.modifiedAt),
            modelID: modelName,
            conditions: UsagePricingConditions(promptSize: .init(tokenCount: tokens.prompt)),
            tokens: tokens)
    }
}
