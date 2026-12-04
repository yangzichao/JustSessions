import Foundation
import SQLite3

struct OpenCodeSessionV2MessageReader {
    static let messageQuery =
        "SELECT time_created, type, \(OpenCodeSessionV2Projection.messageData) FROM session_message WHERE id = ?"
    static let partsQuery = """
        SELECT \(OpenCodeSessionV2Projection.partData) FROM session_part
        WHERE message_id = ? AND \(OpenCodeSessionV2Projection.shownPartTypes) ORDER BY ordinal
        """

    private let messageStatement: OpaquePointer
    private let partsStatement: OpaquePointer?

    init(in database: OpaquePointer) throws {
        let hasSessionPartTable = try OpenCodeSchema.hasSessionPartTable(database)
        messageStatement = try OpenCodeDatabase.prepare(Self.messageQuery, in: database)
        do {
            partsStatement = hasSessionPartTable ? try OpenCodeDatabase.prepare(Self.partsQuery, in: database) : nil
        } catch {
            sqlite3_finalize(messageStatement)
            throw error
        }
    }

    func message(id: String) throws -> (message: OpenCodeSessionV2Message, byteCount: Int)? {
        sqlite3_reset(messageStatement)
        sqlite3_clear_bindings(messageStatement)
        OpenCodeDatabase.bind(id, at: 1, in: messageStatement)
        switch sqlite3_step(messageStatement) {
        case SQLITE_ROW: break
        case SQLITE_DONE: return nil
        default: throw OpenCodeDatabaseError.unreadable
        }
        guard let type = OpenCodeDatabase.text(messageStatement, column: 1),
            let bytes = sqlite3_column_blob(messageStatement, 2)
        else { return nil }
        let data = Data(bytes: bytes, count: Int(sqlite3_column_bytes(messageStatement, 2)))
        guard let object = ConversationMetadata.object(from: data) else { return nil }
        let timestamp = Date(timeIntervalSince1970: Double(sqlite3_column_int64(messageStatement, 0)) / 1_000)
        guard type == "assistant" else {
            return (OpenCodeSessionV2Message(type: type, timestamp: timestamp, data: object, content: []), data.count)
        }
        let parts = try self.parts(ofMessage: id)
        let inlineContent = object["content"] as? [[String: Any]] ?? []
        return (
            OpenCodeSessionV2Message(type: type, timestamp: timestamp, data: object, content: parts.parts + inlineContent),
            data.count + parts.byteCount
        )
    }

    private func parts(ofMessage id: String) throws -> (parts: [[String: Any]], byteCount: Int) {
        guard let partsStatement else { return ([], 0) }
        sqlite3_reset(partsStatement)
        sqlite3_clear_bindings(partsStatement)
        OpenCodeDatabase.bind(id, at: 1, in: partsStatement)
        var parts: [[String: Any]] = []
        var byteCount = 0
        var result = sqlite3_step(partsStatement)
        while result == SQLITE_ROW {
            if let bytes = sqlite3_column_blob(partsStatement, 0) {
                let data = Data(bytes: bytes, count: Int(sqlite3_column_bytes(partsStatement, 0)))
                byteCount += data.count
                if let part = ConversationMetadata.object(from: data) { parts.append(part) }
            }
            result = sqlite3_step(partsStatement)
        }
        guard result == SQLITE_DONE else { throw OpenCodeDatabaseError.unreadable }
        return (parts, byteCount)
    }

    func close() {
        sqlite3_finalize(messageStatement)
        if let partsStatement { sqlite3_finalize(partsStatement) }
    }
}
