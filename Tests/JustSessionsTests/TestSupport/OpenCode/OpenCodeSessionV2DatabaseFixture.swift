import Foundation

/// An OpenCode 2 database with the session tables OpenCode 2.4.4 creates, optionally beside the 1.x tables a database
/// upgraded from 1.x keeps, or without `session_part`, as before OpenCode 2.2.1.
struct OpenCodeSessionV2DatabaseFixture {
    static let sessionTables = """
        CREATE TABLE session_v2 (id text PRIMARY KEY, project_id text NOT NULL, workspace_id text, parent_id text,
            fork_session_id text, fork_boundary text, slug text NOT NULL, directory text NOT NULL, path text, title text,
            version text NOT NULL, share_url text, summary_additions integer, summary_deletions integer, summary_files integer,
            summary_diffs text, metadata text, cost real DEFAULT 0 NOT NULL, tokens_input integer DEFAULT 0 NOT NULL,
            tokens_output integer DEFAULT 0 NOT NULL, tokens_reasoning integer DEFAULT 0 NOT NULL,
            tokens_cache_read integer DEFAULT 0 NOT NULL, tokens_cache_write integer DEFAULT 0 NOT NULL, revert text,
            permission text, agent text, model text, time_created integer NOT NULL, time_updated integer NOT NULL,
            time_busy integer, time_idle integer, time_viewed integer, idle_outcome text, time_compacting integer,
            time_archived integer, time_suspended integer, resume_attempts integer DEFAULT 0 NOT NULL);
        CREATE INDEX session_v2_parent_idx ON session_v2 (parent_id);
        CREATE TABLE session_message (id text PRIMARY KEY, session_id text NOT NULL, type text NOT NULL, seq integer NOT NULL,
            time_created integer NOT NULL, time_updated integer NOT NULL, data text NOT NULL);
        CREATE UNIQUE INDEX session_message_session_seq_idx ON session_message (session_id, seq);
        CREATE INDEX session_message_session_type_seq_idx ON session_message (session_id, type, seq);
        """
    static let partTable = """
        CREATE TABLE session_part (message_id text NOT NULL, session_id text NOT NULL, ordinal integer NOT NULL,
            type text NOT NULL, call_id text, time_created integer NOT NULL, time_updated integer NOT NULL, data text NOT NULL,
            CONSTRAINT session_part_pk PRIMARY KEY(message_id, ordinal));
        CREATE INDEX session_part_session_message_idx ON session_part (session_id, message_id, ordinal);
        """
    static let secrets = """
        CREATE TABLE account (id text PRIMARY KEY, email text NOT NULL, url text NOT NULL, access_token text NOT NULL,
            refresh_token text NOT NULL, token_expiry integer, time_created integer NOT NULL, time_updated integer NOT NULL);
        CREATE TABLE credential (id text PRIMARY KEY, value text);
        INSERT INTO account VALUES ('acc_1', 'me@example.com', 'https://opencode.ai', 'secret-access-token',
            'secret-refresh-token', NULL, 1, 1);
        INSERT INTO credential VALUES ('cred_1', 'secret-credential');
        """

    let rows: OpenCodeDatabaseFixture
    var file: URL { rows.file }

    init(file: URL, hasSessionPartTable: Bool = true, keepsLegacyTables: Bool = false) throws {
        rows = try OpenCodeDatabaseFixture(file: file, createsTables: keepsLegacyTables)
        try rows.execute(Self.sessionTables + (hasSessionPartTable ? Self.partTable : "") + (keepsLegacyTables ? "" : Self.secrets))
    }

    /// Adds the OpenCode 2 tables beside a 1.x database's tables, whose rows an upgrade leaves behind.
    init(upgrading rows: OpenCodeDatabaseFixture, hasSessionPartTable: Bool = true) throws {
        self.rows = rows
        try rows.execute(Self.sessionTables + (hasSessionPartTable ? Self.partTable : ""))
    }

    func addSession(
        _ id: String,
        directory: String = "/Users/me/app",
        title: String? = "Fix login",
        parentID: String? = nil,
        updatedAt: Int64 = 1_796_000_000_000,
        archivedAt: Int64? = nil,
        revertMessageID: String? = nil
    ) throws {
        let revert = try revertMessageID.map {
            try Self.json(["messageID": $0, "snapshot": "4b825dc6", "files": [["file": "a.swift", "patch": "secret-revert-patch"]]])
        }
        try rows.execute(
            """
            INSERT INTO session_v2 (id, project_id, parent_id, slug, directory, title, version, revert, time_created,
                time_updated, time_archived) VALUES (?, 'prj_1', ?, 'slug', ?, ?, '2.4.4', ?, ?, ?, ?)
            """,
            [id, parentID, directory, title, revert, updatedAt, updatedAt, archivedAt]
        )
    }

    func addMessage(_ id: String, session: String, type: String, seq: Int64, createdAt: Int64? = nil, data: [String: Any]) throws {
        let createdAt = createdAt ?? 1_796_000_000_000 + seq
        try rows.execute(
            "INSERT INTO session_message VALUES (?, ?, ?, ?, ?, ?, ?)",
            [id, session, type, seq, createdAt, createdAt, try Self.json(data)]
        )
    }

    func addPart(message: String, session: String, ordinal: Int64, data: [String: Any]) throws {
        try rows.execute(
            "INSERT INTO session_part VALUES (?, ?, ?, ?, ?, 1, 1, ?)",
            [message, session, ordinal, data["type"] as? String ?? "text", data["id"] as? String, try Self.json(data)]
        )
    }

    func addUserPrompt(_ id: String, session: String, seq: Int64, text: String, files: [[String: Any]] = []) throws {
        try addMessage(id, session: session, type: "user", seq: seq, data: ["text": text, "files": files, "time": ["created": seq]])
    }

    /// A reply as OpenCode 2.2.1 and later write it: empty inline content, and one `session_part` row for each item.
    func addAssistantReply(_ id: String, session: String, seq: Int64, content: [[String: Any]]) throws {
        try addMessage(id, session: session, type: "assistant", seq: seq, data: Self.assistantData(content: []))
        for (ordinal, item) in content.enumerated() {
            try addPart(message: id, session: session, ordinal: Int64(ordinal), data: item)
        }
    }

    static func assistantData(content: [[String: Any]], error: [String: Any]? = nil) -> [String: Any] {
        var data: [String: Any] = [
            "agent": "build", "model": ["id": "mock-model", "providerID": "mock"], "content": content,
            "snapshot": ["start": "4b825dc6", "end": "4b825dc6", "files": ["secret-snapshot-file.swift"]],
            "time": ["created": 1],
        ]
        if let error { data["error"] = error }
        return data
    }

    static func text(_ text: String) -> [String: Any] {
        ["type": "text", "text": text]
    }

    static func tool(_ name: String, input: [String: Any], output: String = "secret-tool-output") -> [String: Any] {
        [
            "type": "tool", "id": "call_\(name)", "name": name,
            "state": ["status": "completed", "input": input, "content": [["type": "text", "text": output]], "metadata": ["exit": 0]],
            "time": ["created": 1],
        ]
    }

    private static func json(_ object: [String: Any]) throws -> String {
        String(decoding: try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]), as: UTF8.self)
    }
}
