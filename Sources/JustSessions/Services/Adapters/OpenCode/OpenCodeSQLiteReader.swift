import Foundation
import SQLite3

enum OpenCodeSQLiteReader {
    struct Session: Equatable {
        let sessionID: String
        let projectPath: String
        let title: String?
        let updatedAt: Date
        var parentSessionID: String? = nil
    }

    static let sessionsQuery = """
        SELECT id, directory, title, time_updated, parent_id FROM session WHERE time_archived IS NULL
        """
    static let sessionsQueryWithoutArchiving = """
        SELECT id, directory, title, time_updated, parent_id FROM session
        """
    static let sessionV2Query = """
        SELECT id, directory, title, time_updated, parent_id FROM session_v2 WHERE time_archived IS NULL
        """

    static func sessions(in databaseFile: URL) -> [Session] {
        guard FileManager.default.fileExists(atPath: databaseFile.path) else { return [] }
        var database: OpaquePointer?
        guard sqlite3_open_v2(databaseFile.path, &database, SQLITE_OPEN_READONLY, nil) == SQLITE_OK, let database else {
            if let database { sqlite3_close(database) }
            return []
        }
        defer { sqlite3_close(database) }
        sqlite3_busy_timeout(database, 1_000)

        guard let schema = try? OpenCodeSchema.of(database) else { return [] }
        let queries = schema == .sessionV2 ? [sessionV2Query] : [sessionsQuery, sessionsQueryWithoutArchiving]
        var statement: OpaquePointer?
        guard queries.contains(where: { sqlite3_prepare_v2(database, $0, -1, &statement, nil) == SQLITE_OK }) else { return [] }
        defer { sqlite3_finalize(statement) }

        var sessions: [Session] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            guard let sessionID = textColumn(statement, at: 0),
                let projectPath = textColumn(statement, at: 1)
            else { continue }
            sessions.append(
                Session(
                    sessionID: sessionID,
                    projectPath: projectPath,
                    title: textColumn(statement, at: 2),
                    updatedAt: Date(timeIntervalSince1970: Double(sqlite3_column_int64(statement, 3)) / 1_000),
                    parentSessionID: textColumn(statement, at: 4)
                ))
        }
        return sessions
    }

    private static func textColumn(_ statement: OpaquePointer?, at index: Int32) -> String? {
        guard let text = sqlite3_column_text(statement, index) else { return nil }
        return String(cString: text)
    }
}
