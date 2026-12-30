import Foundation
import SQLite3

enum AntigravityDatabase {
    static func open(_ file: URL, writable: Bool = false) throws -> OpaquePointer {
        if writable { return try open(path: file.path, flags: SQLITE_OPEN_READWRITE) }
        // Antigravity leaves a closed conversation in WAL mode without its `-wal` and `-shm` files. Apple's SQLite
        // (3.51 in macOS 26, 3.54 in macOS 27) can't open that read-only unless told the file is immutable.
        let database = try open(path: file.path, flags: SQLITE_OPEN_READONLY)
        guard sqlite3_exec(database, "SELECT count(*) FROM sqlite_schema", nil, nil, nil) == SQLITE_CANTOPEN,
            !FileManager.default.fileExists(atPath: file.path + "-wal")
        else { return database }
        sqlite3_close(database)
        return try open(
            path: URL(fileURLWithPath: file.path).absoluteString + "?immutable=1", flags: SQLITE_OPEN_READONLY | SQLITE_OPEN_URI)
    }

    private static func open(path: String, flags: Int32) throws -> OpaquePointer {
        var database: OpaquePointer?
        guard sqlite3_open_v2(path, &database, flags, nil) == SQLITE_OK, let database else {
            if let database { sqlite3_close(database) }
            throw AntigravityDatabaseError.unreadable
        }
        sqlite3_busy_timeout(database, 2_000)
        return database
    }

    static func execute(_ sql: String, in database: OpaquePointer) throws {
        guard sqlite3_exec(database, sql, nil, nil, nil) == SQLITE_OK else {
            throw AntigravityDatabaseError.unreadable
        }
    }

    static func blob(_ statement: OpaquePointer, column: Int32) -> Data? {
        guard let bytes = sqlite3_column_blob(statement, column) else { return nil }
        return Data(bytes: bytes, count: Int(sqlite3_column_bytes(statement, column)))
    }
}

enum AntigravityDatabaseError: LocalizedError {
    case unreadable

    var errorDescription: String? {
        AppLocalization.string("The Antigravity conversation database could not be read or updated. Close its CLI and try again.")
    }
}
