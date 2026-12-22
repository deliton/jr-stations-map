import Foundation

struct SearchQuery: Equatable {
    let text: String
    let kana: String

    init(_ raw: String) {
        let normalized = raw.precomposedStringWithCompatibilityMapping
            .trimmingCharacters(in: .whitespacesAndNewlines)
        text = normalized
        let reading = NSMutableString(string: normalized)
        _ = CFStringTransform(reading as CFMutableString, nil, kCFStringTransformHiraganaKatakana, true)
        kana = reading as String
    }

    var match: String {
        let plain = StationLibrary.ftsQuery(text)
        let reading = StationLibrary.ftsQuery(kana)
        return plain == reading ? plain : "(\(plain)) OR (\(reading))"
    }

    var bindings: [SQLiteValue] {
        [.text(match), .text(text), .text(kana), .integer(StationLibrary.searchLimit)]
    }
}

extension StationLibrary {
    static func ftsQuery(_ text: String) -> String {
        let tokens = text.split(whereSeparator: \.isWhitespace)
            .map { $0.replacingOccurrences(of: "\"", with: "") }
            .filter { !$0.isEmpty }
        guard !tokens.isEmpty else { return "\"\"" }
        return tokens.map { "\"\($0)\"*" }.joined(separator: " ")
    }

    func loadSearch(_ query: String) throws -> SearchResults {
        let search = SearchQuery(query)
        let stations = try searchStations(search)
        return SearchResults(
            query: query,
            stations: stations,
            lines: try searchLines(search),
            places: try searchPlaces(search),
            stationLines: try linesServing(stations.map(\.id))
        )
    }

    func searchStations(_ query: SearchQuery) throws -> [StationSummary] {
        let sql = """
            SELECT \(Self.stationColumns) FROM station s
            WHERE s.status = 'open' AND s.parent_id IS NULL AND (
                s.id IN (SELECT station_id FROM station_search WHERE station_search MATCH ?1)
                OR s.name_ja LIKE '%' || ?2 || '%' OR s.name_kana LIKE '%' || ?3 || '%'
            )
            ORDER BY s.name_ja = ?2 OR s.name_ja = ?2 || '駅' DESC,
                s.name_ja LIKE ?2 || '%' OR s.name_en LIKE ?2 || '%' OR s.name_kana LIKE ?3 || '%' DESC,
                length(s.name_ja), s.id
            LIMIT ?4
            """
        return try database.rows(sql, query.bindings) { Self.summary($0, from: 0) }
    }

    func searchLines(_ query: SearchQuery) throws -> [LineSummary] {
        let sql = """
            SELECT \(Self.lineColumns) FROM \(Self.lineTables)
            WHERE l.id IN (SELECT line_id FROM line_search WHERE line_search MATCH ?1)
                OR l.name_ja LIKE '%' || ?2 || '%' OR l.name_ja LIKE '%' || ?3 || '%'
            ORDER BY l.name_ja = ?2 OR l.name_en = ?2 DESC,
                l.name_ja LIKE ?2 || '%' OR l.name_en LIKE ?2 || '%' DESC,
                l.name_kind = 'official', l.kind, length(l.name_ja), l.name_ja, l.id
            LIMIT ?4
            """
        return try database.rows(sql, query.bindings) { Self.line($0, from: 0) }
    }

    func searchPlaces(_ query: SearchQuery) throws -> [PlaceSearchHit] {
        let sql = """
            SELECT p.id, p.category, p.name_ja, p.name_en, \(try cityColumns()), p.lat, p.lon FROM place p
            WHERE p.id IN (SELECT place_id FROM place_search WHERE place_search MATCH ?1)
                OR p.name_ja LIKE '%' || ?2 || '%' OR p.name_formal LIKE '%' || ?2 || '%'
                OR p.name_ja LIKE '%' || ?3 || '%'
            ORDER BY p.name_ja = ?2 OR p.name_en = ?2 DESC,
                p.name_ja LIKE ?2 || '%' OR p.name_en LIKE ?2 || '%' DESC,
                length(p.name_ja), p.id
            LIMIT ?4
            """
        return try database.rows(sql, query.bindings) { row in
            PlaceSearchHit(
                id: row.text(0),
                category: row.text(1),
                name: LocalizedText(japanese: row.text(2), translation: row.optionalText(3)),
                city: .either(japanese: row.optionalText(4), english: row.optionalText(5)),
                coordinate: Coordinate(latitude: row.real(6), longitude: row.real(7))
            )
        }
    }

    func linesServing(_ stationIDs: [String]) throws -> [String: [LineSummary]] {
        guard !stationIDs.isEmpty else { return [:] }
        let sql = """
            SELECT COALESCE(st.parent_id, st.id), \(Self.lineColumns) FROM \(Self.lineTables)
            JOIN line_station ls ON ls.line_id = l.id JOIN station st ON st.id = ls.station_id
            WHERE COALESCE(st.parent_id, st.id) IN (\(Self.placeholders(stationIDs.count)))
                AND ls.covered_by IS NULL
            ORDER BY l.kind = 'shinkansen', l.name_kind = 'official', l.rowid
            """
        let rows = try database.rows(sql, stationIDs.map(SQLiteValue.text)) { row in
            (station: row.text(0), line: Self.line(row, from: 1))
        }
        var served: [String: [LineSummary]] = [:]
        for row in rows where !(served[row.station] ?? []).contains(where: { $0.id == row.line.id }) {
            served[row.station, default: []].append(row.line)
        }
        return served
    }
}
