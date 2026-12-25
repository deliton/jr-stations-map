import Foundation
import Testing

@testable import JRStationsMap

struct SQLiteConnectionTests {
    func empty() throws -> SQLiteConnection {
        try SQLiteConnection(url: StationDatabaseTests.emptyFile())
    }

    @Test func nullTextReadsAsEmpty() throws {
        let values = try empty().rows("SELECT NULL UNION ALL SELECT 'Kyoto'") { $0.text(0) }
        #expect(values == ["", "Kyoto"])
    }

    @Test func numbersAndNullsReadAsOptionals() throws {
        let row = try #require(
            try empty().first("SELECT 1.5, NULL, 3, NULL") { row in
                [
                    row.optionalReal(0), row.optionalReal(1), row.optionalInteger(2).map(Double.init),
                    row.optionalInteger(3).map(Double.init),
                ]
            }
        )
        #expect(row == [1.5, nil, 3, nil])
    }

    @Test func errorWhileSteppingFailsTheQuery() throws {
        let database = try empty()
        #expect(throws: StationDatabaseError.query("integer overflow")) {
            try database.rows("SELECT abs(-9223372036854775807 - 1)") { _ in 0 }
        }
    }

    @Test func brokenSQLFailsToPrepare() throws {
        let database = try empty()
        #expect(throws: StationDatabaseError.query("near \"SELEC\": syntax error")) {
            try database.rows("SELEC 1") { _ in 0 }
        }
    }

    @Test func anEmptyFileHasNoVersionOrColumns() throws {
        let database = try empty()
        #expect(try database.userVersion == 0)
        #expect(try database.columns(of: "place").isEmpty)
    }
}
