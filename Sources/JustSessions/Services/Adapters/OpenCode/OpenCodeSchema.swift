import Foundation
import SQLite3

/// Which tables hold a database's sessions. OpenCode 2 writes `session_v2`, `session_message`, and `session_part`;
/// upgrading from 1.x copies every session there and leaves the old `session`, `message`, and `part` tables behind,
/// no longer written, so `session_v2` alone decides. OpenCode 1.18 already has an empty `session_message` table.
enum OpenCodeSchema: Equatable {
    case legacy
    case sessionV2

    static func of(_ database: OpaquePointer) throws -> Self {
        try hasTable(named: "session_v2", in: database) ? .sessionV2 : .legacy
    }

    static func ofDatabase(at file: URL) -> Self? {
        guard let database = try? OpenCodeDatabase.open(file) else { return nil }
        defer { sqlite3_close(database) }
        return try? of(database)
    }

    /// OpenCode 2.2.1 added `session_part`; before it, an assistant message kept its text and tool calls in its data.
    static func hasSessionPartTable(_ database: OpaquePointer) throws -> Bool {
        try hasTable(named: "session_part", in: database)
    }

    var sessionTable: String {
        switch self {
        case .legacy: "session"
        case .sessionV2: "session_v2"
        }
    }

    private static func hasTable(named name: String, in database: OpaquePointer) throws -> Bool {
        let statement = try OpenCodeDatabase.prepare("SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = ?", in: database)
        defer { sqlite3_finalize(statement) }
        OpenCodeDatabase.bind(name, at: 1, in: statement)
        switch sqlite3_step(statement) {
        case SQLITE_ROW: return true
        case SQLITE_DONE: return false
        default: throw OpenCodeDatabaseError.unreadable
        }
    }
}
