import Foundation
import SQLite3

enum OpenCodeDatabase {
    static func open(_ file: URL, writable: Bool = false) throws -> OpaquePointer {
        guard FileManager.default.fileExists(atPath: file.path) else { throw OpenCodeDatabaseError.unreadable }
        var database: OpaquePointer?
        let flags = writable ? SQLITE_OPEN_READWRITE : SQLITE_OPEN_READONLY
        guard sqlite3_open_v2(file.path, &database, flags, nil) == SQLITE_OK, let database else {
            if let database { sqlite3_close(database) }
            throw OpenCodeDatabaseError.unreadable
        }
        sqlite3_busy_timeout(database, 2_000)
        return database
    }

    static func execute(_ sql: String, in database: OpaquePointer) throws {
        guard sqlite3_exec(database, sql, nil, nil, nil) == SQLITE_OK else { throw OpenCodeDatabaseError.unreadable }
    }

    static func prepare(_ sql: String, in database: OpaquePointer) throws -> OpaquePointer {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(database, sql, -1, &statement, nil) == SQLITE_OK, let statement else {
            throw OpenCodeDatabaseError.unreadable
        }
        return statement
    }

    /// Binds text SQLite copies, so `text` need not outlive the call.
    static func bind(_ text: String, at index: Int32, in statement: OpaquePointer) {
        sqlite3_bind_text(statement, index, text, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
    }

    static func text(_ statement: OpaquePointer, column: Int32) -> String? {
        guard let bytes = sqlite3_column_text(statement, column) else { return nil }
        return String(cString: bytes)
    }

    static func containsTopLevelSession(_ sessionID: String, projectPath: String, in file: URL) throws -> Bool {
        let directory = try firstRow(
            of: { "SELECT directory FROM \($0) WHERE id = ? AND parent_id IS NULL" }, sessionID: sessionID, in: file
        ) { text($0, column: 0) }
        return directory == projectPath
    }

    static func containsTopLevelSession(_ sessionID: String, in file: URL) throws -> Bool {
        try firstRow(of: { "SELECT 1 FROM \($0) WHERE id = ? AND parent_id IS NULL" }, sessionID: sessionID, in: file) { _ in true }
            ?? false
    }

    static func containsSession(_ sessionID: String, in file: URL) throws -> Bool {
        try firstRow(of: { "SELECT 1 FROM \($0) WHERE id = ?" }, sessionID: sessionID, in: file) { _ in true } ?? false
    }

    private static func firstRow<Value>(
        of queryOfSessionTable: (_ sessionTable: String) -> String, sessionID: String, in file: URL,
        read: (OpaquePointer) -> Value?
    ) throws -> Value? {
        let database = try open(file)
        defer { sqlite3_close(database) }
        let statement = try prepare(queryOfSessionTable(try OpenCodeSchema.of(database).sessionTable), in: database)
        defer { sqlite3_finalize(statement) }
        bind(sessionID, at: 1, in: statement)
        switch sqlite3_step(statement) {
        case SQLITE_ROW: return read(statement)
        case SQLITE_DONE: return nil
        default: throw OpenCodeDatabaseError.unreadable
        }
    }
}

enum OpenCodeDatabaseError: LocalizedError {
    case unreadable

    var errorDescription: String? {
        AppLocalization.string("The OpenCode session database could not be read. Try again in a moment.")
    }
}
