import Foundation

extension StationLibrary {
    func placeColumns() throws -> Set<String> {
        try cached(.placeColumns) { try database.columns(of: "place") }
    }

    func ferryColumn() throws -> String {
        let columns = try cached(.nearbyColumns) { try database.columns(of: "station_place") }
        return columns.contains("ferry_min") ? "sp.ferry_min" : "NULL"
    }

    func loadPlaces(near stationID: String) throws -> [PlaceSummary] {
        let sql = """
            SELECT p.id, p.category, p.name_ja, p.name_en, p.lat, p.lon, sp.distance_m, sp.walk_min, sp.stops,
            v.name_ja, v.name_en, ph.id, ph.caption_ja, ph.caption_en, ph.url_960, ph.url_1920, ph.width, ph.height,
            ph.author, ph.license, ph.source_url, \(try ferryColumn())
            FROM station_place sp JOIN place p ON p.id = sp.place_id
            LEFT JOIN station v ON v.id = sp.via_station_id
            LEFT JOIN photo ph ON ph.owner_type = 'place' AND ph.owner_id = p.id
            AND ph.position = (SELECT MIN(position) FROM photo WHERE owner_type = 'place' AND owner_id = p.id)
            WHERE sp.station_id = ?1 ORDER BY sp.rank, p.id
            """
        return try database.rows(sql, [.text(stationID)], row: Self.nearbyPlace)
    }

    static func nearbyPlace(_ row: SQLiteRow) -> PlaceSummary {
        PlaceSummary(
            id: row.text(0),
            category: row.text(1),
            name: LocalizedText(japanese: row.text(2), translation: row.optionalText(3)),
            coordinate: Coordinate(latitude: row.real(4), longitude: row.real(5)),
            meters: row.integer(6),
            walkMinutes: row.integer(7),
            stops: row.optionalInteger(8),
            via: row.optionalText(9).map { LocalizedText(japanese: $0, translation: row.optionalText(10)) },
            ferryMinutes: row.optionalInteger(21),
            photo: photo(in: row, from: 11)
        )
    }

    func cityColumns() throws -> String {
        let columns = try placeColumns()
        return columns.isSuperset(of: ["city_ja", "city_en"]) ? "city_ja, city_en" : "NULL, NULL"
    }

    func websiteColumn() throws -> String {
        try placeColumns().contains("website") ? "website" : "NULL"
    }

    func sourceColumn() throws -> String {
        try placeColumns().contains("source") ? "source" : "NULL"
    }

    func loadPlace(id: String) throws -> PlaceDetail? {
        let sql = """
            SELECT id, category, name_ja, name_en, name_formal, \(try cityColumns()), lat, lon, founded, height_m,
            heritage, summary_ja, summary_en, history_ja_md, history_en_md, notes_ja_md, notes_en_md,
            \(try websiteColumn()), \(try sourceColumn()) FROM place WHERE id = ?1
            """
        guard var place = try database.first(sql, [.text(id)], row: Self.place) else { return nil }
        place.photos = try photos(owner: "place", id: id)
        place.stations = try stations(nearPlace: id)
        place.sources = try sources(owner: "place", id: id)
        return place
    }

    static func place(_ row: SQLiteRow) -> PlaceDetail {
        let text = { (column: Int32) in
            LocalizedText.either(japanese: row.optionalText(column), english: row.optionalText(column + 1))
        }
        return PlaceDetail(
            id: row.text(0),
            category: row.text(1),
            name: LocalizedText(japanese: row.text(2), translation: row.optionalText(3)),
            formalName: row.optionalText(4),
            city: text(5),
            coordinate: Coordinate(latitude: row.real(7), longitude: row.real(8)),
            founded: row.optionalText(9),
            heightMeters: row.optionalReal(10),
            heritage: row.optionalText(11),
            summary: text(12),
            history: text(14),
            notes: text(16),
            website: row.optionalText(18).flatMap(PlaceDetail.website),
            dataSource: row.optionalText(19)
        )
    }

    func stations(nearPlace id: String) throws -> [PlaceStation] {
        let sql = """
            SELECT \(Self.stationColumns), sp.walk_min, \(try ferryColumn()) FROM station_place sp
            JOIN station s ON s.id = sp.station_id WHERE sp.place_id = ?1 AND sp.via_station_id IS NULL
            ORDER BY sp.distance_m, s.id LIMIT 3
            """
        return try database.rows(sql, [.text(id)]) { row in
            PlaceStation(
                station: Self.summary(row, from: 0), walkMinutes: row.integer(8), ferryMinutes: row.optionalInteger(9)
            )
        }
    }
}
