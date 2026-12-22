import MapKit

enum MapProbe {
    static let isOld = UserDefaults.standard.bool(forKey: "probeOld")

    static let start: MKCoordinateRegion? = UserDefaults.standard.string(forKey: "probeRegion").flatMap { text in
        let numbers = text.split(separator: ",").compactMap { Double($0) }
        guard numbers.count == 3 else { return nil }
        return MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: numbers[0], longitude: numbers[1]),
            span: MKCoordinateSpan(latitudeDelta: numbers[2], longitudeDelta: numbers[2])
        )
    }
}

extension StationDatabase {
    func oldPaths(_ connection: SQLiteConnection) throws -> [LinePath] {
        let sql = """
            SELECT line.id, line.color, line_shape.polyline FROM line_shape
            JOIN line ON line.id = line_shape.line_id ORDER BY line.name_kind, line.id
            """
        return try connection.rows(sql) { row in
            row.text(2).split(separator: " ").enumerated().map { index, piece in
                LinePath(
                    id: "\(row.text(0)) old \(index)", lineID: row.text(0),
                    color: LineColor.color(row.optionalText(1)),
                    coordinates: EncodedPolyline.decode(String(piece))
                )
            }
        }.flatMap(\.self)
    }
}

extension LinePath {
    func crosses(_ area: StationArea) -> Bool {
        let latitudes = coordinates.map(\.latitude)
        let longitudes = coordinates.map(\.longitude)
        guard let south = latitudes.min(), let north = latitudes.max() else { return false }
        guard let west = longitudes.min(), let east = longitudes.max() else { return false }
        return south <= area.north && north >= area.south && west <= area.east && east >= area.west
    }
}
