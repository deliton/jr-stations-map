import Foundation
import MapKit
import SwiftUI

struct StationRecord: Identifiable {
    let id: String
    let title: String
    let latitude: Double
    let longitude: Double
    var lineColors: [String] = []
    var lineCount = 0
    var clearance = Double.infinity

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var place: Coordinate {
        Coordinate(latitude: latitude, longitude: longitude)
    }

    var pinColor: Color {
        lineCount > 1 ? StationDot.interchange : LineColor.color(lineColors.first)
    }
}

struct StationArea {
    let south: Double
    let north: Double
    let west: Double
    let east: Double

    init(region: MKCoordinateRegion) {
        south = region.center.latitude - region.span.latitudeDelta / 2
        north = region.center.latitude + region.span.latitudeDelta / 2
        west = region.center.longitude - region.span.longitudeDelta / 2
        east = region.center.longitude + region.span.longitudeDelta / 2
    }

    init(south: Double, north: Double, west: Double, east: Double) {
        self.south = south
        self.north = north
        self.west = west
        self.east = east
    }

    func widened(by share: Double) -> StationArea {
        let height = (north - south) * share
        let width = (east - west) * share
        return StationArea(south: south - height, north: north + height, west: west - width, east: east + width)
    }

    func contains(_ point: Coordinate) -> Bool {
        (south...north).contains(point.latitude) && (west...east).contains(point.longitude)
    }
}

struct ShapeRow {
    let lineID: String
    let hex: String?
    let polylines: String
}

enum StationLanguage: Equatable {
    case japanese
    case english

    static func preferred(_ languages: [String] = Locale.preferredLanguages) -> StationLanguage {
        let supported = languages.first { $0.hasPrefix("ja") || $0.hasPrefix("en") }
        return supported?.hasPrefix("ja") == true ? .japanese : .english
    }

    var title: String {
        switch self {
        case .japanese: "COALESCE(name_ja, name_en, id)"
        case .english: "COALESCE(name_en, name_ja, id)"
        }
    }
}

enum StationDatabaseError: Error, Equatable {
    case open(String)
    case query(String)
}

final class StationDatabase {
    static let resourceName = "jr-stations"
    private let connection: SQLiteConnection

    init(url: URL) throws {
        connection = try SQLiteConnection(url: url)
    }

    static func bundledURL(in bundle: Bundle = .main) throws -> URL {
        guard let url = bundle.url(forResource: resourceName, withExtension: "sqlite") else {
            throw StationDatabaseError.open("\(resourceName).sqlite is not in the app bundle")
        }
        return url
    }

    static func bundled(in bundle: Bundle = .main) throws -> StationDatabase {
        try StationDatabase(url: bundledURL(in: bundle))
    }

    func stations(language: StationLanguage = .preferred()) throws -> [StationRecord] {
        let sql = """
            WITH served AS (
                SELECT line_station.station_id AS station,
                MAX(COUNT(DISTINCT line.name_ja), COUNT(DISTINCT line.color)) AS lines,
                GROUP_CONCAT(DISTINCT line.color) AS colors
                FROM line_station JOIN line ON line.id = line_station.line_id
                WHERE line_station.covered_by IS NULL OR line_station.covered_by = line_station.line_id
                GROUP BY line_station.station_id
            ), shared AS (
                SELECT station_id AS station, COUNT(*) AS others FROM station_other_line GROUP BY station_id
            )
            SELECT id, \(language.title), lat, lon, served.colors, IFNULL(served.lines, 0)
            FROM station LEFT JOIN served ON served.station = id LEFT JOIN shared ON shared.station = id
            WHERE status = 'open' AND parent_id IS NULL
            ORDER BY 6 DESC, IFNULL(shared.others, 0) DESC, id
            """
        let ranked = try connection.rows(sql) { row in
            StationRecord(
                id: row.text(0), title: row.text(1), latitude: row.real(2), longitude: row.real(3),
                lineColors: row.text(4).split(separator: ",").map(String.init).sorted(),
                lineCount: row.integer(5)
            )
        }
        let clearances = StationDensity.clearances(ranked.map(\.place))
        return zip(ranked, clearances).map { station, clearance in
            var placed = station
            placed.clearance = clearance
            return placed
        }
    }

    func linePaths(_ detail: LineDetail) throws -> [LinePath] {
        let sql = """
            SELECT line.id, line.color, line_shape.polyline FROM line_shape
            JOIN line ON line.id = line_shape.line_id WHERE line_shape.zoom = ?1
            ORDER BY line.name_kind, line.id
            """
        return try connection.rows(sql, [.real(detail.zoom)]) { row in
            ShapeRow(lineID: row.text(0), hex: row.optionalText(1), polylines: row.text(2))
        }
        .flatMap { row in
            row.polylines.split(separator: " ").enumerated().map { index, piece in
                LinePath(
                    id: "\(row.lineID) \(detail.rawValue) \(index)",
                    lineID: row.lineID,
                    color: LineColor.color(row.hex),
                    coordinates: EncodedPolyline.decode(String(piece))
                )
            }
        }
    }
}
