import Foundation
import SQLite3

final class UsageLedgerConnection {
    private static let busyTimeoutMilliseconds: Int32 = 5_000

    private let database: OpaquePointer
    private var statements: [String: UsageLedgerStatement] = [:]

    init(path: String) throws {
        var opened: OpaquePointer?
        let resultCode = sqlite3_open_v2(
            path, &opened, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_NOMUTEX, nil)
        guard resultCode == SQLITE_OK, let opened else {
            sqlite3_close_v2(opened)
            throw UsageLedgerError(resultCode: resultCode, message: String(cString: sqlite3_errstr(resultCode)))
        }
        database = opened
        sqlite3_busy_timeout(database, Self.busyTimeoutMilliseconds)
    }

    deinit {
        for statement in statements.values { statement.finalize() }
        sqlite3_close_v2(database)
    }

    var lastInsertedRow: Int64 { sqlite3_last_insert_rowid(database) }

    func execute(_ sql: String) throws {
        let resultCode = sqlite3_exec(database, sql, nil, nil, nil)
        guard resultCode == SQLITE_OK else { throw error(resultCode) }
    }

    func statement(_ sql: String) throws -> UsageLedgerStatement {
        if let prepared = statements[sql] { return prepared }
        var prepared: OpaquePointer?
        let resultCode = sqlite3_prepare_v3(database, sql, -1, UInt32(SQLITE_PREPARE_PERSISTENT), &prepared, nil)
        guard resultCode == SQLITE_OK, let prepared else { throw error(resultCode) }
        let statement = UsageLedgerStatement(prepared, of: database)
        statements[sql] = statement
        return statement
    }

    func transaction<Result>(_ body: () throws -> Result) throws -> Result {
        try execute("BEGIN IMMEDIATE")
        do {
            let result = try body()
            try execute("COMMIT")
            return result
        } catch {
            try? execute("ROLLBACK")
            throw error
        }
    }

    private func error(_ resultCode: Int32) -> UsageLedgerError {
        UsageLedgerError(resultCode: resultCode, message: String(cString: sqlite3_errmsg(database)))
    }
}
