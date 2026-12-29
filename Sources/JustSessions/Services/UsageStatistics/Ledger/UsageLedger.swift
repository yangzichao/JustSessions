import Foundation

actor UsageLedger {
    private let file: URL?
    private let timeZone: @Sendable () -> TimeZone
    private var openConnection: UsageLedgerConnection?

    /// Without a file, the counts last until the ledger is closed.
    init(file: URL?, timeZone: @escaping @Sendable () -> TimeZone = { .current }) {
        self.file = file
        self.timeZone = timeZone
    }

    nonisolated var isSaved: Bool { file.map { FileManager.default.fileExists(atPath: $0.path) } ?? false }

    func close() { openConnection = nil }

    func savedSources() throws -> [String: SavedUsageSource] {
        let statement = try connection().statement("SELECT key, byte_count, modified_at, position FROM source")
        var saved: [String: SavedUsageSource] = [:]
        try statement.eachRow {
            guard let key = statement.text(0), let position = statement.text(3) else { return }
            saved[key] = SavedUsageSource(
                version: UsageSourceVersion(byteCount: statement.integer(1), modifiedAt: statement.real(2)), encodedPosition: position)
        }
        return saved
    }

    /// In one transaction, so a source's position never says more was counted than is.
    func record(_ readings: [UsageReading]) throws {
        guard !readings.isEmpty else { return }
        let connection = try connection()
        try connection.transaction {
            var recording = UsageLedgerRecording(connection: connection, timeZone: timeZone())
            for reading in readings { try recording.record(reading) }
            try recording.saveTotals()
        }
    }

    func totals(since firstDay: UsageDay?) throws -> [DailyUsageTotal] {
        let statement = try connection().statement(
            """
            SELECT day, session, model.name, conditions, responses, uncached_input, cache_read, cache_write, long_lived_cache_write,
                output, web_searches, recorded_cost, credits
            FROM daily_total JOIN model ON model.id = daily_total.model WHERE day >= ?
            """)
        var totals: [DailyUsageTotal] = []
        try statement.eachRow(.integer(firstDay?.number ?? .min)) {
            totals.append(
                DailyUsageTotal(
                    day: UsageDay(number: statement.integer(0)), session: statement.integer(1), modelID: statement.text(2) ?? "",
                    conditions: UsagePricingConditions(ledgerValue: statement.integer(3)),
                    sums: UsageSums(
                        responseCount: statement.integer(4),
                        tokens: TokenCounts(
                            uncachedInput: statement.integer(5), cacheRead: statement.integer(6), cacheWrite: statement.integer(7),
                            longLivedCacheWrite: statement.integer(8), output: statement.integer(9)),
                        webSearchCount: statement.integer(10), recordedCostInUSD: statement.real(11), credits: statement.real(12))))
        }
        return totals
    }

    func sessions() throws -> [Int64: UsageSession] {
        let statement = try connection().statement(
            "SELECT id, provider, host, conversation_id, parent_conversation_id, project_path FROM session")
        var sessions: [Int64: UsageSession] = [:]
        try statement.eachRow {
            guard let provider = statement.text(1).flatMap(ConversationProvider.init(rawValue:)), let host = statement.text(2),
                let conversationID = statement.text(3), let parentConversationID = statement.text(4)
            else { return }
            sessions[statement.integer(0)] = UsageSession(
                provider: provider, host: host.isEmpty ? .thisMac : .ssh(host), conversationID: conversationID,
                parentConversationID: parentConversationID.isEmpty ? nil : parentConversationID, projectPath: statement.text(5))
        }
        return sessions
    }

    func lastCompletedUpdate() throws -> Date? {
        let statement = try connection().statement("SELECT completed_at FROM completed_update")
        return try statement.firstRow { Date(timeIntervalSince1970: statement.real(0)) }
    }

    func updateCompleted(at date: Date) throws {
        try connection().statement("INSERT OR REPLACE INTO completed_update VALUES (1, ?)").run(.real(date.timeIntervalSince1970))
    }

    private func connection() throws -> UsageLedgerConnection {
        if let openConnection { return openConnection }
        let connection = try file.map(UsageLedgerFile.open) ?? UsageLedgerFile.openInMemory()
        openConnection = connection
        return connection
    }
}

struct SavedUsageSource: Sendable {
    let version: UsageSourceVersion
    let encodedPosition: String

    var position: UsageReadPosition? {
        try? JSONDecoder().decode(UsageReadPosition.self, from: Data(encodedPosition.utf8))
    }
}
