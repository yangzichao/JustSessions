import Foundation
import SQLite3

enum UsageLedgerFile {
    private static let companionSuffixes = ["", "-wal", "-shm"]

    /// Moves a damaged ledger aside and starts a new one, which counts every session that still exists again.
    static func open(_ file: URL) throws -> UsageLedgerConnection {
        try FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(), withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        do {
            return try openCreatingTables(at: file.path)
        } catch let error as UsageLedgerError where [SQLITE_CORRUPT, SQLITE_NOTADB].contains(error.resultCode) {
            for suffix in companionSuffixes {
                let damaged = file.path + ".damaged" + suffix
                try? FileManager.default.removeItem(atPath: damaged)
                try? FileManager.default.moveItem(atPath: file.path + suffix, toPath: damaged)
            }
            return try openCreatingTables(at: file.path)
        }
    }

    static func openInMemory() throws -> UsageLedgerConnection {
        try openCreatingTables(at: ":memory:")
    }

    private static func openCreatingTables(at path: String) throws -> UsageLedgerConnection {
        let connection = try UsageLedgerConnection(path: path)
        try connection.execute("PRAGMA journal_mode = WAL; PRAGMA synchronous = NORMAL; PRAGMA cache_size = -65536;")
        try connection.transaction {
            let versionStatement = try connection.statement("PRAGMA user_version")
            switch try versionStatement.firstRow(read: { versionStatement.integer(0) }) {
            case UsageLedgerSchema.version: break
            case 0: try connection.execute(UsageLedgerSchema.creation)
            default:
                throw UsageLedgerError(
                    resultCode: SQLITE_MISMATCH, message: AppLocalization.string("they are from a newer version of JustSessions"))
            }
        }
        return connection
    }
}
