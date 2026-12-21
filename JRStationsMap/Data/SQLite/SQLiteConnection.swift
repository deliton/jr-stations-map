import Foundation
import SQLite3

enum SQLiteValue: Hashable, Sendable {
    case text(String)
    case real(Double)
    case integer(Int)
}

struct SQLiteRow {
    let statement: OpaquePointer

    func text(_ column: Int32) -> String {
        optionalText(column) ?? ""
    }

    func optionalText(_ column: Int32) -> String? {
        guard sqlite3_column_type(statement, column) != SQLITE_NULL else { return nil }
        return sqlite3_column_text(statement, column).map { String(cString: $0) }
    }

    func real(_ column: Int32) -> Double {
        sqlite3_column_double(statement, column)
    }

    func optionalReal(_ column: Int32) -> Double? {
        sqlite3_column_type(statement, column) == SQLITE_NULL ? nil : real(column)
    }

    func integer(_ column: Int32) -> Int {
        Int(sqlite3_column_int64(statement, column))
    }

    func optionalInteger(_ column: Int32) -> Int? {
        sqlite3_column_type(statement, column) == SQLITE_NULL ? nil : integer(column)
    }
}

final class SQLiteConnection {
    private let handle: OpaquePointer

    init(url: URL) throws {
        var pointer: OpaquePointer?
        let status = sqlite3_open_v2(url.path, &pointer, SQLITE_OPEN_READONLY, nil)
        guard status == SQLITE_OK, let pointer else {
            sqlite3_close(pointer)
            throw StationDatabaseError.open(String(cString: sqlite3_errstr(status)))
        }
        handle = pointer
    }

    deinit {
        sqlite3_close(handle)
    }

    func rows<Row>(_ sql: String, _ values: [SQLiteValue] = [], row: (SQLiteRow) -> Row) throws -> [Row] {
        let statement = try prepare(sql)
        defer { sqlite3_finalize(statement) }
        for (index, value) in values.enumerated() {
            bind(value, at: Int32(index + 1), in: statement)
        }
        var result: [Row] = []
        var status = sqlite3_step(statement)
        while status == SQLITE_ROW {
            result.append(row(SQLiteRow(statement: statement)))
            status = sqlite3_step(statement)
        }
        guard status == SQLITE_DONE else { throw failure() }
        return result
    }

    func first<Row>(_ sql: String, _ values: [SQLiteValue] = [], row: (SQLiteRow) -> Row) throws -> Row? {
        try rows(sql + " LIMIT 1", values, row: row).first
    }

    func columns(of table: String) throws -> Set<String> {
        Set(try rows("SELECT name FROM pragma_table_info(?1)", [.text(table)]) { $0.text(0) })
    }

    var userVersion: Int {
        get throws {
            try rows("PRAGMA user_version") { $0.integer(0) }.reduce(0, +)
        }
    }

    private func prepare(_ sql: String) throws -> OpaquePointer {
        var pointer: OpaquePointer?
        guard sqlite3_prepare_v2(handle, sql, -1, &pointer, nil) == SQLITE_OK, let pointer else {
            throw failure()
        }
        return pointer
    }

    private func bind(_ value: SQLiteValue, at index: Int32, in statement: OpaquePointer) {
        switch value {
        case .text(let text):
            sqlite3_bind_text(statement, index, text, -1, Self.transient)
        case .real(let number):
            sqlite3_bind_double(statement, index, number)
        case .integer(let number):
            sqlite3_bind_int64(statement, index, Int64(number))
        }
    }

    private func failure() -> StationDatabaseError {
        .query(String(cString: sqlite3_errmsg(handle)))
    }

    private static var transient: sqlite3_destructor_type {
        unsafeBitCast(-1, to: sqlite3_destructor_type.self)
    }
}
