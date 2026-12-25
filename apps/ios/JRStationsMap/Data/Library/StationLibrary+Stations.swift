import Foundation

extension StationLibrary {
    static let stationColumns = "s.id, s.name_ja, s.name_en, s.name_kana, s.lat, s.lon, s.city_ja, s.city_en"

    static func summary(_ row: SQLiteRow, from column: Int32) -> StationSummary {
        StationSummary(
            id: row.text(column),
            name: LocalizedText(japanese: row.text(column + 1), translation: row.optionalText(column + 2)),
            reading: row.optionalText(column + 3),
            coordinate: Coordinate(latitude: row.real(column + 4), longitude: row.real(column + 5)),
            city: .either(japanese: row.optionalText(column + 6), english: row.optionalText(column + 7))
        )
    }

    static func photo(_ row: SQLiteRow) -> Photo? {
        photo(in: row, from: 0)
    }

    static func photo(in row: SQLiteRow, from first: Int32) -> Photo? {
        guard let id = row.optionalText(first), let address = row.optionalText(first + 3),
            let url = URL(string: address)
        else { return nil }
        return Photo(
            id: id,
            caption: .either(japanese: row.optionalText(first + 1), english: row.optionalText(first + 2)),
            url: url,
            largeURL: row.optionalText(first + 4).flatMap(URL.init(string:)),
            width: row.integer(first + 5),
            height: row.integer(first + 6),
            author: row.text(first + 7),
            license: row.text(first + 8),
            sourceURL: URL(string: row.text(first + 9))
        )
    }

    func photos(owner: String, id: String) throws -> [Photo] {
        let sql = """
            SELECT id, caption_ja, caption_en, url_960, url_1920, width, height, author, license, source_url
            FROM photo WHERE owner_type = ?1 AND owner_id = ?2 ORDER BY position
            """
        return try database.rows(sql, [.text(owner), .text(id)], row: Self.photo).compactMap { $0 }
    }

    func loadStation(id: String) throws -> StationDetail? {
        let sql =
            "SELECT \(Self.stationColumns), s.prefecture_ja, s.prefecture_en, s.opened_on, s.building_year, "
            + "s.about_ja, s.about_en FROM station s WHERE s.id = ?1"
        let found = try database.first(sql, [.text(id)]) { row in
            (
                summary: Self.summary(row, from: 0),
                prefecture: LocalizedText.either(japanese: row.optionalText(8), english: row.optionalText(9)),
                opened: row.optionalText(10),
                buildingYear: row.optionalInteger(11),
                about: LocalizedText.either(japanese: row.optionalText(12), english: row.optionalText(13))
            )
        }
        guard let found else { return nil }
        return StationDetail(
            summary: found.summary,
            prefecture: found.prefecture,
            opened: found.opened,
            buildingYear: found.buildingYear,
            about: found.about,
            codes: try codes(of: id),
            operators: try operators(of: id),
            lines: try lines(at: id),
            otherLines: try otherLines(at: id),
            photos: try photos(owner: "station", id: id)
        )
    }

    func family(of id: String) throws -> [SQLiteValue] {
        let children = try database.rows("SELECT id FROM station WHERE parent_id = ?1 ORDER BY id", [.text(id)]) {
            $0.text(0)
        }
        return ([id] + children).map(SQLiteValue.text)
    }

    static func placeholders(_ count: Int) -> String {
        (1...max(1, count)).map { "?\($0)" }.joined(separator: ", ")
    }

    func codes(of id: String) throws -> [String] {
        let family = try family(of: id)
        let sql = "SELECT station_numbers FROM station WHERE id IN (\(Self.placeholders(family.count)))"
        let words = try database.rows(sql, family) { $0.optionalText(0) ?? "" }
            .flatMap { $0.split(separator: " ").map(String.init) }
        var seen = Set<String>()
        return words.filter { seen.insert($0).inserted }
    }

    func operators(of id: String) throws -> [StationOperator] {
        let family = try family(of: id)
        let sql = """
            SELECT DISTINCT o.id, o.name_ja, o.name_en FROM station_operator so
            JOIN operator o ON o.id = so.operator_id
            WHERE so.station_id IN (\(Self.placeholders(family.count))) ORDER BY o.rowid
            """
        return try database.rows(sql, family) { row in
            StationOperator(
                id: row.text(0),
                name: LocalizedText(japanese: row.text(1), translation: row.optionalText(2))
            )
        }
    }

    func otherLines(at id: String) throws -> [OtherLine] {
        let sql = """
            SELECT operator_name_ja, operator_name_en, line_name_ja, line_name_en
            FROM station_other_line WHERE station_id = ?1 ORDER BY rowid
            """
        return try database.rows(sql, [.text(id)]) { row in
            LocalizedText.either(japanese: row.optionalText(2), english: row.optionalText(3)).map {
                OtherLine(
                    operatorName: .either(japanese: row.optionalText(0), english: row.optionalText(1)),
                    lineName: $0
                )
            }
        }
        .compactMap { $0 }
    }

    func loadNearest(to coordinate: Coordinate, limit: Int) throws -> [NearbyStation] {
        var found: [NearbyStation] = []
        for span in [0.05, 0.25, 1.0, 5.0] {
            found = try stations(around: coordinate, span: span)
                .map { NearbyStation(station: $0, meters: coordinate.meters(to: $0.coordinate)) }
                .sorted { $0.meters < $1.meters }
            let reach = coordinate.reach(ofDegrees: span)
            if found.count >= limit, found.prefix(limit).allSatisfy({ $0.meters <= reach }) {
                break
            }
        }
        return Array(found.prefix(limit))
    }

    func stations(around coordinate: Coordinate, span: Double) throws -> [StationSummary] {
        let sql = """
            SELECT \(Self.stationColumns) FROM station s
            WHERE s.status = 'open' AND s.parent_id IS NULL
            AND s.lat BETWEEN ?1 AND ?2 AND s.lon BETWEEN ?3 AND ?4
            """
        let bounds: [SQLiteValue] = [
            .real(coordinate.latitude - span), .real(coordinate.latitude + span),
            .real(coordinate.longitude - span), .real(coordinate.longitude + span),
        ]
        return try database.rows(sql, bounds) { Self.summary($0, from: 0) }
    }
}
