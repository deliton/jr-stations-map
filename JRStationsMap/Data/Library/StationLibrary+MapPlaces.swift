import Foundation

extension StationLibrary {
    func mapPlaces(_ layer: PinLayer, in area: StationArea, limit: Int) throws -> [MapPlaceRecord] {
        let bounds = [area.south, area.north, area.west, area.east].map(SQLiteValue.real)
        let sights = PlaceKind.sightCategories.map(SQLiteValue.text)
        let filter = sights.indices.map { "?\(bounds.count + 1 + $0)" }.joined(separator: ", ")
        let sql = """
            SELECT p.id, p.category, p.lat, p.lon, p.name_ja, p.name_en, p.heritage IS NOT NULL,
            (SELECT MIN(walk_min) FROM station_place WHERE place_id = p.id) AS walk
            FROM place p WHERE p.lat BETWEEN ?1 AND ?2 AND p.lon BETWEEN ?3 AND ?4
            AND p.category \(layer == .sights ? "IN" : "NOT IN") (\(filter))
            ORDER BY p.heritage IS NULL,
            (SELECT COUNT(*) FROM photo WHERE owner_type = 'place' AND owner_id = p.id) DESC, walk, p.id
            LIMIT \(limit)
            """
        return try database.rows(sql, bounds + sights) { row in
            MapPlaceRecord(
                id: row.text(0),
                category: row.text(1),
                name: LocalizedText(japanese: row.text(4), translation: row.optionalText(5)),
                coordinate: Coordinate(latitude: row.real(2), longitude: row.real(3)),
                isLandmark: row.integer(6) == 1,
                walkMinutes: row.optionalInteger(7)
            )
        }
    }
}
