import Foundation

extension StationLibrary {
    static let traceZoom = 10

    func profile(of line: LineSummary, stops: [LineStop]) throws -> LineProfile {
        let traits = try database.first("SELECT symbol, name_kind FROM line WHERE id = ?1", [.text(line.id)]) {
            (symbol: $0.optionalText(0), isPopular: $0.text(1) == "popular")
        }
        return LineProfile(
            line: line,
            stops: stops,
            symbol: traits?.symbol,
            isPopularName: traits?.isPopular ?? false,
            sections: try sections(of: line.id),
            covering: try lines(ids: Self.coveringIDs(stops)),
            branchNames: try branchNames(stops),
            shape: try shape(of: line.id)
        )
    }

    static func coveringIDs(_ stops: [LineStop]) -> [String] {
        var seen = Set<String>()
        return stops.compactMap(\.coveredBy).filter { seen.insert($0).inserted }
    }

    func lines(ids: [String]) throws -> [LineSummary] {
        guard !ids.isEmpty else { return [] }
        let sql = "SELECT \(Self.lineColumns) FROM \(Self.lineTables) WHERE l.id IN (\(Self.placeholders(ids.count)))"
        let found = try database.rows(sql, ids.map(SQLiteValue.text)) { Self.line($0, from: 0) }
        return ids.compactMap { id in found.first { $0.id == id } }
    }

    func sections(of id: String) throws -> [LineSection] {
        let sql = """
            SELECT sec.seq, f.name_ja, f.name_en, t.name_ja, t.name_en, \(Self.lineColumns)
            FROM line_section sec JOIN line l ON l.id = sec.official_line_id JOIN operator o ON o.id = l.operator_id
            JOIN station f ON f.id = sec.from_station_id JOIN station t ON t.id = sec.to_station_id
            WHERE sec.line_id = ?1 ORDER BY sec.seq
            """
        return try database.rows(sql, [.text(id)]) { row in
            LineSection(
                sequence: row.integer(0),
                line: Self.line(row, from: 5),
                start: LocalizedText(japanese: row.text(1), translation: row.optionalText(2)),
                end: LocalizedText(japanese: row.text(3), translation: row.optionalText(4))
            )
        }
    }

    func branchNames(_ stops: [LineStop]) throws -> [String: LocalizedText] {
        var seen = Set<String>()
        let junctions = stops.compactMap(\.branch).filter { !$0.hasPrefix("part-") && seen.insert($0).inserted }
        guard !junctions.isEmpty else { return [:] }
        let sql = "SELECT id, name_ja, name_en FROM station WHERE id IN (\(Self.placeholders(junctions.count)))"
        let rows = try database.rows(sql, junctions.map(SQLiteValue.text)) { row in
            (row.text(0), LocalizedText(japanese: row.text(1), translation: row.optionalText(2)))
        }
        return Dictionary(rows, uniquingKeysWith: { first, _ in first })
    }

    func shape(of id: String) throws -> [String] {
        let sql = "SELECT polyline FROM line_shape WHERE line_id = ?1 ORDER BY zoom = ?2 DESC, zoom DESC"
        let polyline = try database.first(sql, [.text(id), .integer(Self.traceZoom)]) { $0.text(0) }
        return (polyline ?? "").split(separator: " ").map(String.init)
    }
}
