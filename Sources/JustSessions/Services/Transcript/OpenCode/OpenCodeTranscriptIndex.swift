import Foundation
import SQLite3

/// The messages of one OpenCode session that its preview shows, in the order OpenCode shows them: by creation
/// time, then id, in OpenCode 1, and by `seq` in OpenCode 2. After `/undo`, OpenCode hides the undone message and every
/// later one until `/redo` or the next prompt, so they are left out here too, and a note stands in for them.
struct OpenCodeTranscriptIndex {
    let schema: OpenCodeSchema
    let messageIDs: [String]
    let hasUndoneMessages: Bool

    var recordCount: Int { messageIDs.count + (hasUndoneMessages ? 1 : 0) }

    static let messageIDsQuery = "SELECT id FROM message WHERE session_id = ? ORDER BY time_created, id"
    static let undoneMessageQuery = """
        SELECT CASE WHEN json_valid(revert) THEN json_extract(revert, '$.messageID') END FROM session WHERE id = ?
        """
    static let sessionV2MessagesQuery = """
        SELECT id, seq FROM session_message WHERE session_id = ? AND \(OpenCodeSessionV2Projection.shownMessageTypes) ORDER BY seq
        """
    static let sessionV2UndoneSequenceQuery = """
        SELECT message.seq FROM session_v2 AS session JOIN session_message AS message
            ON message.session_id = session.id
            AND message.id = CASE WHEN json_valid(session.revert) THEN json_extract(session.revert, '$.messageID') END
        WHERE session.id = ?
        """

    static func read(sessionID: String, in database: OpaquePointer) throws -> Self {
        switch try OpenCodeSchema.of(database) {
        case .legacy: try readLegacy(sessionID: sessionID, in: database)
        case .sessionV2: try readSessionV2(sessionID: sessionID, in: database)
        }
    }

    private static func readLegacy(sessionID: String, in database: OpaquePointer) throws -> Self {
        let undoneMessageID = try firstText(of: undoneMessageQuery, sessionID: sessionID, in: database)
        var messageIDs: [String] = []
        var hasUndoneMessages = false
        try forEachRow(of: messageIDsQuery, sessionID: sessionID, in: database) { statement in
            guard let id = OpenCodeDatabase.text(statement, column: 0) else { return true }
            if id == undoneMessageID {
                hasUndoneMessages = true
                return false
            }
            messageIDs.append(id)
            return true
        }
        return Self(schema: .legacy, messageIDs: messageIDs, hasUndoneMessages: hasUndoneMessages)
    }

    private static func readSessionV2(sessionID: String, in database: OpaquePointer) throws -> Self {
        let undoneSequence = try firstText(of: sessionV2UndoneSequenceQuery, sessionID: sessionID, in: database).flatMap(Int64.init)
        var messageIDs: [String] = []
        var hasUndoneMessages = false
        try forEachRow(of: sessionV2MessagesQuery, sessionID: sessionID, in: database) { statement in
            guard let id = OpenCodeDatabase.text(statement, column: 0) else { return true }
            if let undoneSequence, sqlite3_column_int64(statement, 1) >= undoneSequence {
                hasUndoneMessages = true
                return false
            }
            messageIDs.append(id)
            return true
        }
        return Self(schema: .sessionV2, messageIDs: messageIDs, hasUndoneMessages: hasUndoneMessages)
    }

    private static func forEachRow(
        of query: String, sessionID: String, in database: OpaquePointer, continuesAfter: (OpaquePointer) -> Bool
    ) throws {
        let statement = try OpenCodeDatabase.prepare(query, in: database)
        defer { sqlite3_finalize(statement) }
        OpenCodeDatabase.bind(sessionID, at: 1, in: statement)
        var result = sqlite3_step(statement)
        while result == SQLITE_ROW {
            try Task.checkCancellation()
            guard continuesAfter(statement) else { return }
            result = sqlite3_step(statement)
        }
        guard result == SQLITE_DONE else { throw OpenCodeDatabaseError.unreadable }
    }

    private static func firstText(of query: String, sessionID: String, in database: OpaquePointer) throws -> String? {
        let statement = try OpenCodeDatabase.prepare(query, in: database)
        defer { sqlite3_finalize(statement) }
        OpenCodeDatabase.bind(sessionID, at: 1, in: statement)
        switch sqlite3_step(statement) {
        case SQLITE_ROW: return OpenCodeDatabase.text(statement, column: 0)
        case SQLITE_DONE: return nil
        default: throw OpenCodeDatabaseError.unreadable
        }
    }
}

struct OpenCodeTranscriptMessageReader {
    static let query = "SELECT time_created, \(OpenCodeTranscriptMessage.dataProjection) FROM message WHERE id = ?"

    private let statement: OpaquePointer

    init(in database: OpaquePointer) throws {
        statement = try OpenCodeDatabase.prepare(Self.query, in: database)
    }

    func message(id: String) throws -> OpenCodeTranscriptMessage? {
        sqlite3_reset(statement)
        sqlite3_clear_bindings(statement)
        OpenCodeDatabase.bind(id, at: 1, in: statement)
        switch sqlite3_step(statement) {
        case SQLITE_ROW:
            let data = sqlite3_column_blob(statement, 1).map { Data(bytes: $0, count: Int(sqlite3_column_bytes(statement, 1))) }
            return OpenCodeTranscriptMessage(id: id, createdAtMilliseconds: sqlite3_column_int64(statement, 0), data: data)
        case SQLITE_DONE:
            return nil
        default:
            throw OpenCodeDatabaseError.unreadable
        }
    }

    func close() {
        sqlite3_finalize(statement)
    }
}
