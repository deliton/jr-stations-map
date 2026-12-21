import Foundation

extension StationLibrary {
    static let lineColumns = """
        l.id, l.name_ja, l.name_en, l.color, l.kind, o.name_ja, o.name_en, l.toward_start_ja, l.toward_start_en,
        l.toward_end_ja, l.toward_end_en, l.name_kind, l.official_line_ja
        """
    static let lineTables = "line l JOIN operator o ON o.id = l.operator_id"

    static func line(_ row: SQLiteRow, from column: Int32) -> LineSummary {
        LineSummary(
            id: row.text(column),
            name: LocalizedText(japanese: row.text(column + 1), translation: row.optionalText(column + 2)),
            colorHex: row.optionalText(column + 3),
            kind: LineKind(data: row.text(column + 4)),
            operatorName: LocalizedText(japanese: row.text(column + 5), translation: row.optionalText(column + 6)),
            towardStart: .either(japanese: row.optionalText(column + 7), english: row.optionalText(column + 8)),
            towardEnd: .either(japanese: row.optionalText(column + 9), english: row.optionalText(column + 10)),
            isPopularName: row.text(column + 11) == "popular",
            officialName: row.optionalText(column + 12)
        )
    }

    func lines(at id: String) throws -> [StationLine] {
        let family = try family(of: id)
        let sql = """
            SELECT \(Self.lineColumns), ls.station_code FROM \(Self.lineTables)
            JOIN line_station ls ON ls.line_id = l.id
            WHERE ls.station_id IN (\(Self.placeholders(family.count)))
            ORDER BY l.kind = 'shinkansen', l.name_kind = 'official', l.rowid
            """
        let found = try database.rows(sql, family) { row in
            StationLine(line: Self.line(row, from: 0), code: row.optionalText(13))
        }
        var seen = Set<String>()
        return found.filter { seen.insert($0.id).inserted }
    }

    static func shown(_ lines: [StationLine]) -> [StationLine] {
        let covered = lines.filter(\.line.isPopularName).compactMap(\.line.officialName)
        return lines.filter { entry in
            entry.line.isPopularName || !covered.contains { $0.contains(entry.line.name.japanese) }
        }
    }

    func loadLine(id: String) throws -> LineProfile? {
        let select = "SELECT \(Self.lineColumns) FROM \(Self.lineTables) WHERE l.id = ?1"
        guard let line = try database.first(select, [.text(id)], row: { Self.line($0, from: 0) }) else { return nil }
        let sql = """
            SELECT \(Self.stationColumns), ls.seq, ls.station_code, ls.branch, ls.covered_by FROM line_station ls
            JOIN station s ON s.id = ls.station_id WHERE ls.line_id = ?1 ORDER BY ls.seq, s.id
            """
        let stops = try database.rows(sql, [.text(id)]) { row in
            LineStop(
                station: Self.summary(row, from: 0), sequence: row.integer(8), code: row.optionalText(9),
                branch: row.optionalText(10), coveredBy: row.optionalText(11)
            )
        }
        return try profile(of: line, stops: stops)
    }
}
