/// `response` keeps every response once, by its key, and `daily_total` keeps their sums for each session, day, model, and
/// pricing conditions, so Statistics adds up days and never responses.
enum UsageLedgerSchema {
    static let version: Int64 = 1

    static let creation = """
        CREATE TABLE session (
            id INTEGER PRIMARY KEY, provider TEXT NOT NULL, host TEXT NOT NULL, conversation_id TEXT NOT NULL,
            parent_conversation_id TEXT NOT NULL, project_path TEXT, UNIQUE (conversation_id, parent_conversation_id));
        CREATE TABLE source (
            key TEXT PRIMARY KEY, byte_count INTEGER NOT NULL, modified_at REAL NOT NULL, position TEXT NOT NULL) WITHOUT ROWID;
        CREATE TABLE model (id INTEGER PRIMARY KEY, name TEXT NOT NULL UNIQUE);
        CREATE TABLE response (
            key INTEGER PRIMARY KEY, daily_total INTEGER NOT NULL, responded_at INTEGER NOT NULL, uncached_input INTEGER NOT NULL,
            cache_read INTEGER NOT NULL, cache_write INTEGER NOT NULL, long_lived_cache_write INTEGER NOT NULL,
            output INTEGER NOT NULL, web_searches INTEGER NOT NULL, recorded_cost REAL, credits REAL);
        CREATE TABLE daily_total (
            id INTEGER PRIMARY KEY, day INTEGER NOT NULL, session INTEGER NOT NULL, model INTEGER NOT NULL,
            conditions INTEGER NOT NULL, responses INTEGER NOT NULL DEFAULT 0, uncached_input INTEGER NOT NULL DEFAULT 0,
            cache_read INTEGER NOT NULL DEFAULT 0, cache_write INTEGER NOT NULL DEFAULT 0,
            long_lived_cache_write INTEGER NOT NULL DEFAULT 0, output INTEGER NOT NULL DEFAULT 0,
            web_searches INTEGER NOT NULL DEFAULT 0, recorded_cost REAL NOT NULL DEFAULT 0, credits REAL NOT NULL DEFAULT 0,
            UNIQUE (day, session, model, conditions));
        CREATE TABLE completed_update (id INTEGER PRIMARY KEY CHECK (id = 1), completed_at REAL NOT NULL);
        PRAGMA user_version = \(version);
        """
}
