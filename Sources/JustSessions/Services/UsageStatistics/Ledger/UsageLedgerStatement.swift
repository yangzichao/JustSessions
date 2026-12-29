import SQLite3

final class UsageLedgerStatement {
    enum Value {
        case integer(Int64)
        case real(Double)
        case text(String)
        case null
    }

    private static let copiesText = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

    private let statement: OpaquePointer
    private let database: OpaquePointer

    init(_ statement: OpaquePointer, of database: OpaquePointer) {
        self.statement = statement
        self.database = database
    }

    func finalize() { sqlite3_finalize(statement) }

    func run(_ values: Value...) throws { try run(values) }

    func run(_ values: [Value]) throws {
        _ = try firstRow(values) {}
    }

    func firstRow<Result>(_ values: Value..., read: () -> Result) throws -> Result? { try firstRow(values, read: read) }

    func firstRow<Result>(_ values: [Value], read: () -> Result) throws -> Result? {
        defer { sqlite3_reset(statement) }
        bind(values)
        return try step() ? read() : nil
    }

    func eachRow(_ values: Value..., read: () throws -> Void) throws {
        defer { sqlite3_reset(statement) }
        bind(values)
        while try step() { try read() }
    }

    func integer(_ column: Int32) -> Int64 { sqlite3_column_int64(statement, column) }
    func real(_ column: Int32) -> Double { sqlite3_column_double(statement, column) }
    func text(_ column: Int32) -> String? { sqlite3_column_text(statement, column).map { String(cString: $0) } }

    private func bind(_ values: [Value]) {
        for (index, value) in values.enumerated() {
            let parameter = Int32(index + 1)
            switch value {
            case .integer(let integer): sqlite3_bind_int64(statement, parameter, integer)
            case .real(let real): sqlite3_bind_double(statement, parameter, real)
            case .text(let text): sqlite3_bind_text(statement, parameter, text, -1, Self.copiesText)
            case .null: sqlite3_bind_null(statement, parameter)
            }
        }
    }

    private func step() throws -> Bool {
        switch sqlite3_step(statement) {
        case SQLITE_ROW: return true
        case SQLITE_DONE: return false
        case let resultCode:
            throw UsageLedgerError(resultCode: resultCode, message: String(cString: sqlite3_errmsg(database)))
        }
    }
}
