import Foundation

extension StationLibrary {
    static let foldOptions: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive, .widthInsensitive]

    static func ftsQuery(_ text: String) -> String? {
        let tokens = text.split(whereSeparator: \.isWhitespace)
            .map { $0.replacingOccurrences(of: "\"", with: "") }
            .filter { !$0.isEmpty }
        guard !tokens.isEmpty else { return nil }
        return tokens.map { "\"\($0)\"*" }.joined(separator: " ")
    }

    static func folded(_ text: String) -> String {
        text.folding(options: foldOptions, locale: nil)
    }

    static func matches(_ text: LocalizedText, _ query: String) -> Bool {
        folded(text.japanese).contains(query) || folded(text.english).contains(query)
    }

    func loadSearch(_ query: String) throws -> SearchResults {
        SearchResults(
            query: query,
            stations: try searchStations(query),
            lines: try searchLines(query),
            places: try searchPlaces(query)
        )
    }

    func searchStations(_ query: String) throws -> [StationSummary] {
        let sql = """
            SELECT \(Self.stationColumns) FROM station s
            WHERE s.status = 'open' AND s.parent_id IS NULL AND (
                s.id IN (SELECT station_id FROM station_search WHERE station_search MATCH ?1)
                OR s.name_ja LIKE '%' || ?2 || '%' OR s.name_kana LIKE '%' || ?2 || '%'
            )
            ORDER BY s.name_ja = ?2 OR s.name_ja = ?2 || '駅' DESC,
                s.name_ja LIKE ?2 || '%' OR s.name_en LIKE ?2 || '%' OR s.name_kana LIKE ?2 || '%' DESC,
                length(s.name_ja), s.id
            LIMIT ?3
            """
        let match = Self.ftsQuery(query) ?? "\"\""
        return try database.rows(sql, [.text(match), .text(query), .integer(Self.searchLimit)]) {
            Self.summary($0, from: 0)
        }
    }

    func searchLines(_ query: String) throws -> [LineSummary] {
        let folded = Self.folded(query)
        return Array(try allLines().filter { Self.matches($0.name, folded) }.prefix(Self.searchLimit))
    }

    func searchPlaces(_ query: String) throws -> [PlaceSearchHit] {
        let sql = """
            SELECT id, category, name_ja, name_en, \(try cityColumns()) FROM place
            WHERE name_ja LIKE '%' || ?1 || '%' OR name_en LIKE '%' || ?1 || '%'
            ORDER BY name_ja LIKE ?1 || '%' OR name_en LIKE ?1 || '%' DESC, length(name_ja), id LIMIT ?2
            """
        return try database.rows(sql, [.text(query), .integer(Self.searchLimit)]) { row in
            PlaceSearchHit(
                id: row.text(0),
                category: row.text(1),
                name: LocalizedText(japanese: row.text(2), translation: row.optionalText(3)),
                city: .either(japanese: row.optionalText(4), english: row.optionalText(5))
            )
        }
    }
}
