import Foundation

/// Adds the responses of one transaction. A response counted before moves or grows; it is never counted twice.
struct UsageLedgerRecording {
    private struct TotalKey: Hashable {
        let day: UsageDay
        let session: Int64
        let model: Int64
        let conditions: UsagePricingConditions
    }

    private struct SavedResponse {
        let response: ResponseUsage
        let total: Int64
    }

    private let connection: UsageLedgerConnection
    private let timeZone: TimeZone
    private var models: [String: Int64] = [:]
    private var totals: [TotalKey: Int64] = [:]
    private var changes: [Int64: UsageSums] = [:]

    init(connection: UsageLedgerConnection, timeZone: TimeZone) {
        self.connection = connection
        self.timeZone = timeZone
    }

    mutating func record(_ reading: UsageReading) throws {
        if !reading.responses.isEmpty {
            let session = try row(of: reading.source.session, projectPath: reading.projectPath)
            for response in reading.responses { try record(response, in: session) }
        }
        try connection.statement("INSERT OR REPLACE INTO source VALUES (?, ?, ?, ?)").run(
            .text(reading.source.key), .integer(reading.source.version.byteCount), .real(reading.source.version.modifiedAt),
            .text(String(decoding: try JSONEncoder().encode(reading.position), as: UTF8.self)))
    }

    func saveTotals() throws {
        let update = try connection.statement(
            """
            UPDATE daily_total SET responses = responses + ?, uncached_input = uncached_input + ?, cache_read = cache_read + ?,
                cache_write = cache_write + ?, long_lived_cache_write = long_lived_cache_write + ?, output = output + ?,
                web_searches = web_searches + ?, recorded_cost = recorded_cost + ?, credits = credits + ? WHERE id = ?
            """)
        for (total, change) in changes {
            try update.run(
                .integer(change.responseCount), .integer(change.tokens.uncachedInput), .integer(change.tokens.cacheRead),
                .integer(change.tokens.cacheWrite), .integer(change.tokens.longLivedCacheWrite), .integer(change.tokens.output),
                .integer(change.webSearchCount), .real(change.recordedCostInUSD), .real(change.credits), .integer(total))
        }
        if changes.values.contains(where: { $0.responseCount < 0 }) {
            try connection.statement("DELETE FROM daily_total WHERE responses = 0").run()
        }
    }

    private mutating func record(_ response: ResponseUsage, in session: Int64) throws {
        guard let saved = try savedResponse(withKey: response.key) else {
            let total = try total(of: response, in: session)
            try save(response, in: total)
            changes[total, default: UsageSums()].add(response)
            return
        }
        let merged = saved.response.merged(with: response)
        let isFirstWrittenHere = response.respondedAt < saved.response.respondedAt
        guard merged != saved.response || isFirstWrittenHere else { return }
        let total = try total(of: merged, in: isFirstWrittenHere ? session : try sessionRow(ofTotal: saved.total))
        try save(merged, in: total)
        changes[saved.total, default: UsageSums()].remove(saved.response)
        changes[total, default: UsageSums()].add(merged)
    }

    private func savedResponse(withKey key: Int64) throws -> SavedResponse? {
        let statement = try connection.statement(
            """
            SELECT daily_total, responded_at, model.name, conditions, response.uncached_input, response.cache_read,
                response.cache_write, response.long_lived_cache_write, response.output, response.web_searches,
                response.recorded_cost, response.credits
            FROM response JOIN daily_total ON daily_total.id = daily_total JOIN model ON model.id = model WHERE key = ?
            """)
        return try statement.firstRow(.integer(key)) {
            SavedResponse(
                response: ResponseUsage(
                    key: key, respondedAt: statement.integer(1), modelID: statement.text(2) ?? "",
                    conditions: UsagePricingConditions(ledgerValue: statement.integer(3)),
                    tokens: TokenCounts(
                        uncachedInput: statement.integer(4), cacheRead: statement.integer(5), cacheWrite: statement.integer(6),
                        longLivedCacheWrite: statement.integer(7), output: statement.integer(8)),
                    webSearchCount: statement.integer(9), recordedCostInUSD: statement.real(10), credits: statement.real(11)),
                total: statement.integer(0))
        }
    }

    private func save(_ response: ResponseUsage, in total: Int64) throws {
        try connection.statement("INSERT OR REPLACE INTO response VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)").run(
            .integer(response.key), .integer(total), .integer(response.respondedAt), .integer(response.tokens.uncachedInput),
            .integer(response.tokens.cacheRead), .integer(response.tokens.cacheWrite), .integer(response.tokens.longLivedCacheWrite),
            .integer(response.tokens.output), .integer(response.webSearchCount),
            response.recordedCostInUSD == 0 ? .null : .real(response.recordedCostInUSD),
            response.credits == 0 ? .null : .real(response.credits))
    }

    private mutating func total(of response: ResponseUsage, in session: Int64) throws -> Int64 {
        let key = TotalKey(
            day: UsageDay(containing: response.respondedAt, in: timeZone), session: session, model: try row(ofModel: response.modelID),
            conditions: response.conditions)
        if let total = totals[key] { return total }
        let values: [UsageLedgerStatement.Value] = [
            .integer(key.day.number), .integer(key.session), .integer(key.model), .integer(key.conditions.ledgerValue),
        ]
        let total = try rowID(
            find: "SELECT id FROM daily_total WHERE day = ? AND session = ? AND model = ? AND conditions = ?",
            insert: "INSERT INTO daily_total (day, session, model, conditions) VALUES (?, ?, ?, ?)", values)
        totals[key] = total
        return total
    }

    private func sessionRow(ofTotal total: Int64) throws -> Int64 {
        let statement = try connection.statement("SELECT session FROM daily_total WHERE id = ?")
        return try statement.firstRow(.integer(total)) { statement.integer(0) } ?? 0
    }

    private mutating func row(ofModel modelID: String) throws -> Int64 {
        if let model = models[modelID] { return model }
        let model = try rowID(
            find: "SELECT id FROM model WHERE name = ?", insert: "INSERT INTO model (name) VALUES (?)", [.text(modelID)])
        models[modelID] = model
        return model
    }

    private func row(of session: UsageSession, projectPath: String?) throws -> Int64 {
        let row = try rowID(
            find: """
                SELECT id FROM session WHERE conversation_id = ?1 AND parent_conversation_id = ?2 AND provider = ?3 AND host = ?4
                """,
            insert: "INSERT INTO session (conversation_id, parent_conversation_id, provider, host) VALUES (?, ?, ?, ?)",
            [
                .text(session.conversationID), .text(session.parentConversationID ?? ""), .text(session.provider.rawValue),
                .text(session.host.sshDestination ?? ""),
            ])
        if let projectPath = session.projectPath ?? projectPath {
            try connection.statement("UPDATE session SET project_path = ?1 WHERE id = ?2 AND project_path IS NOT ?1")
                .run(.text(projectPath), .integer(row))
        }
        return row
    }

    private func rowID(find: String, insert: String, _ values: [UsageLedgerStatement.Value]) throws -> Int64 {
        let find = try connection.statement(find)
        if let found = try find.firstRow(values, read: { find.integer(0) }) { return found }
        try connection.statement(insert).run(values)
        return connection.lastInsertedRow
    }
}
