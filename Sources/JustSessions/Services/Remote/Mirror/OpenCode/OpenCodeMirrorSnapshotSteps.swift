import Foundation

struct OpenCodeMirrorSnapshotStep: Encodable, Equatable {
    let statement: String
    let fallbackWhenSomethingIsMissing: String?
    let skippedWithoutSourceTable: String?

    init(_ statement: String, fallbackWhenSomethingIsMissing: String? = nil, skippedWithoutSourceTable: String? = nil) {
        self.statement = statement
        self.fallbackWhenSomethingIsMissing = fallbackWhenSomethingIsMissing
        self.skippedWithoutSourceTable = skippedWithoutSourceTable
    }
}

/// The statements that copy a host's OpenCode sessions into a snapshot with the same tables, one list for each
/// schema (`OpenCodeSchema`).
struct OpenCodeMirrorSnapshotSteps: Encodable, Equatable {
    let legacy: [OpenCodeMirrorSnapshotStep]
    let sessionV2: [OpenCodeMirrorSnapshotStep]

    static let all = Self(legacy: legacySteps, sessionV2: sessionV2Steps)

    /// A database from before OpenCode recorded archiving still lists, and a host whose SQLite lacks JSON functions
    /// copies messages and parts whole.
    static let legacySteps: [OpenCodeMirrorSnapshotStep] = [
        OpenCodeMirrorSnapshotStep(
            """
            CREATE TABLE session (id TEXT PRIMARY KEY, parent_id TEXT, directory TEXT, title TEXT, time_created INTEGER,
                time_updated INTEGER, time_archived INTEGER, revert TEXT)
            """
        ),
        OpenCodeMirrorSnapshotStep(
            "CREATE TABLE message (id TEXT PRIMARY KEY, session_id TEXT, time_created INTEGER, time_updated INTEGER, data TEXT)"),
        OpenCodeMirrorSnapshotStep(
            """
            CREATE TABLE part (id TEXT PRIMARY KEY, message_id TEXT, session_id TEXT, time_created INTEGER,
                time_updated INTEGER, data TEXT)
            """
        ),
        OpenCodeMirrorSnapshotStep(
            """
            INSERT INTO session SELECT id, parent_id, directory, title, time_created, time_updated, time_archived, revert
            FROM source.session WHERE parent_id IS NULL AND time_archived IS NULL
            """,
            fallbackWhenSomethingIsMissing: """
                INSERT INTO session (id, parent_id, directory, title, time_updated)
                SELECT id, parent_id, directory, title, time_updated FROM source.session WHERE parent_id IS NULL
                """
        ),
        OpenCodeMirrorSnapshotStep(
            """
            INSERT INTO message SELECT id, session_id, time_created, time_updated, \(OpenCodeTranscriptMessage.dataProjection)
            FROM source.message WHERE session_id IN (SELECT id FROM session)
            """,
            fallbackWhenSomethingIsMissing: """
                INSERT INTO message SELECT id, session_id, time_created, time_updated, data
                FROM source.message WHERE session_id IN (SELECT id FROM session)
                """
        ),
        OpenCodeMirrorSnapshotStep(
            """
            INSERT INTO part SELECT id, message_id, session_id, time_created, time_updated, \(OpenCodeTranscriptParts.dataProjection)
            FROM source.part WHERE session_id IN (SELECT id FROM session) AND \(OpenCodeTranscriptParts.typeFilter)
            """,
            fallbackWhenSomethingIsMissing: """
                INSERT INTO part SELECT id, message_id, session_id, time_created, time_updated, data
                FROM source.part WHERE session_id IN (SELECT id FROM session)
                """
        ),
        OpenCodeMirrorSnapshotStep("CREATE INDEX message_session_time_created_id_idx ON message (session_id, time_created, id)"),
        OpenCodeMirrorSnapshotStep("CREATE INDEX part_message_id_id_idx ON part (message_id, id)"),
    ]

    /// Every message keeps its row, so an undo can still find the message it starts at, but only the messages a
    /// preview shows keep their data. A host whose SQLite lacks JSON functions copies the session's revert and the
    /// data of messages and parts whole. The snapshot always has a `session_part` table, empty from a host whose
    /// OpenCode predates it (`OpenCodeSchema.hasSessionPartTable`).
    static let sessionV2Steps: [OpenCodeMirrorSnapshotStep] = [
        OpenCodeMirrorSnapshotStep(
            """
            CREATE TABLE session_v2 (id TEXT PRIMARY KEY, parent_id TEXT, directory TEXT, title TEXT, time_created INTEGER,
                time_updated INTEGER, time_archived INTEGER, revert TEXT)
            """
        ),
        OpenCodeMirrorSnapshotStep(
            """
            CREATE TABLE session_message (id TEXT PRIMARY KEY, session_id TEXT, type TEXT, seq INTEGER, time_created INTEGER,
                time_updated INTEGER, data TEXT)
            """
        ),
        OpenCodeMirrorSnapshotStep(
            """
            CREATE TABLE session_part (message_id TEXT, session_id TEXT, ordinal INTEGER, type TEXT, time_created INTEGER,
                time_updated INTEGER, data TEXT, PRIMARY KEY (message_id, ordinal))
            """
        ),
        OpenCodeMirrorSnapshotStep(
            """
            INSERT INTO session_v2 SELECT id, parent_id, directory, title, time_created, time_updated, time_archived,
                CASE WHEN json_valid(revert) THEN json_object('messageID', json_extract(revert, '$.messageID')) END
            FROM source.session_v2 WHERE parent_id IS NULL AND time_archived IS NULL
            """,
            fallbackWhenSomethingIsMissing: """
                INSERT INTO session_v2 SELECT id, parent_id, directory, title, time_created, time_updated, time_archived, revert
                FROM source.session_v2 WHERE parent_id IS NULL AND time_archived IS NULL
                """
        ),
        OpenCodeMirrorSnapshotStep(
            """
            INSERT INTO session_message SELECT id, session_id, type, seq, time_created, time_updated,
                CASE WHEN \(OpenCodeSessionV2Projection.shownMessageTypes) THEN \(OpenCodeSessionV2Projection.messageData) END
            FROM source.session_message WHERE session_id IN (SELECT id FROM session_v2)
            """,
            fallbackWhenSomethingIsMissing: """
                INSERT INTO session_message SELECT id, session_id, type, seq, time_created, time_updated,
                    CASE WHEN \(OpenCodeSessionV2Projection.shownMessageTypes) THEN data END
                FROM source.session_message WHERE session_id IN (SELECT id FROM session_v2)
                """
        ),
        OpenCodeMirrorSnapshotStep(
            """
            INSERT INTO session_part SELECT message_id, session_id, ordinal, type, time_created, time_updated,
                \(OpenCodeSessionV2Projection.partData)
            FROM source.session_part
            WHERE session_id IN (SELECT id FROM session_v2) AND \(OpenCodeSessionV2Projection.shownPartTypes)
            """,
            fallbackWhenSomethingIsMissing: """
                INSERT INTO session_part SELECT message_id, session_id, ordinal, type, time_created, time_updated, data
                FROM source.session_part
                WHERE session_id IN (SELECT id FROM session_v2) AND \(OpenCodeSessionV2Projection.shownPartTypes)
                """,
            skippedWithoutSourceTable: "session_part"
        ),
        OpenCodeMirrorSnapshotStep("CREATE INDEX session_message_session_seq_idx ON session_message (session_id, seq)"),
    ]

    /// `all` as a JSON object of arrays of objects, which is also a Python dict; a step without a fallback leaves the
    /// key out, as JSON's `null` is not Python.
    static var json: String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.withoutEscapingSlashes, .sortedKeys]
        let data = (try? encoder.encode(all)) ?? Data(#"{"legacy":[],"sessionV2":[]}"#.utf8)
        return String(decoding: data, as: UTF8.self)
    }
}
